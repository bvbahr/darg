// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Produces the classic 4x4 golden fixture (on main as src/tests/fixtures/classic_4x4_golden.json): the
// classic 4x4 assembled by skelly's own code at the pinned commit, so darg's port of the rule is tested
// against the original rather than against itself.
// Run it again only when toolchain/vehicle-sources.json moves the skelly pin, then set the fixture's
// `produced.skelly_commit` to the new commit:
//
//   git -C <skelly> worktree add <scratch>/skelly <pinned commit>
//   cd <scratch>/skelly && git submodule update --init packages/skelly-assets && npm ci && npm run assets:setup
//   cp <darg>/tools/skelly-golden/classic_4x4.test.ts packages/deadvox/test/dargGolden.test.ts
//   cd packages/deadvox && DARG_GOLDEN=<out>.json npx vitest run test/dargGolden.test.ts
//
// then wrap the output in the fixture's `produced` header, and remove the worktree.

import { writeFileSync } from 'node:fs';
import { assembledVehicle } from '@skelly/engine/internal/core/vehicleBlueprint.ts';
import { suspensionOf } from '@skelly/engine/internal/core/vehicleSuspension.ts';
import { staticLoadShares } from '@skelly/engine/internal/core/vehicleWeight.ts';
import { assembledBuild, rollingRadius } from '@skelly/engine/vehicles';
import { it } from 'vitest';
import { driveSpikeRegistry, parkedCars } from './driveSpikeSupport.ts';

it('writes the classic 4x4 golden', () => {
  const registry = driveSpikeRegistry();
  const car = parkedCars(registry).find(({ blueprint }) => blueprint === 'classic_4x4')!;
  const whole = assembledBuild(registry, car.vehicle);
  const spinning = new Set(
    registry.vehicleBlueprints.get('classic_4x4')!.fittings.filter((f) => f.spin).map((f) => f.id),
  );
  // The chassis is the same rule with the road wheels taken off; the stowed spare stays on it.
  const chassis = assembledVehicle('chassis', whole.fittings.filter((f) => !spinning.has(f.id)), whole.stowed);
  const body = ({ massKg, centreOfMass, inertiaDiagonal, fittings, stowed }: typeof whole) => ({
    massKg,
    centreOfMass,
    inertiaDiagonal,
    fittings: fittings.length,
    stowed: stowed.length,
    boxes: fittings.reduce((n, f) => n + f.collision.length, 0) + stowed.reduce((n, s) => n + s.collision.length, 0),
  });
  const wheels = whole.fittings
    .filter((f) => spinning.has(f.id))
    .map((f) => {
      const at = registry.vehicleBlueprints.get('classic_4x4')!.fittings.find((g) => g.id === f.id)!.at;
      return { id: f.id, massKg: f.massKg, centreOfMass: f.centreOfMass, rollingRadius: rollingRadius(at, f.collision) };
    });
  const stowed = whole.stowed.map((s) => ({
    slot: s.slot,
    item: s.item.type,
    massKg: s.massKg,
    centreOfMass: s.centreOfMass,
  }));
  // How the car drives, as skelly's contact models read it: each road wheel's role and ratings, and the
  // drive plan from the engine to the axles.
  const { model } = car;
  const plan = model.drive!;
  const driving = {
    wheels: model.wheels.map((w, index) => ({
      id: w.fittingId,
      axle: w.axle,
      rollingRadius: w.rollingRadiusMetres,
      width: w.widthMetres,
      massKg: w.massKg,
      steered: w.steered,
      leg: w.leg ?? -1,
      brake: model.brakes[index],
      tyre: w.tyre,
    })),
    engine: plan.engine,
    gearbox: plan.gearbox,
    lowRange: plan.lowRange ?? 1,
    legs: plan.legs.map(({ fittingId, share, finalDrive }) => ({ id: fittingId, share, finalDrive })),
    couplings: plan.couplings.map(({ outputs }) => outputs),
    // Each road wheel's share of the whole car's weight at rest, by skelly's lever rule.
    staticLoadShares: staticLoadShares(
      model.wheels.map(({ axle }) => axle),
      whole.centreOfMass,
    ),
    // The beams its suspension parts make of the road wheels, by index into `wheels`.
    suspensionBeams: suspensionOf(
      whole.fittings,
      model.wheels.map(({ fittingId, axle }) => ({ fittingId, axle })),
    ).beams,
  };
  writeFileSync(
    process.env.DARG_GOLDEN!,
    JSON.stringify({ whole: body(whole), chassis: body(chassis), wheels, stowed, driving }, null, 2),
  );
});
