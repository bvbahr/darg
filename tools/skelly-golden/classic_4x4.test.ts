// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// Writes tools/skelly-golden/classic_4x4_golden.json whole: the classic 4x4 assembled by skelly's own code at
// the pinned commit, so darg's port of the rule is tested against the original rather than against itself.
// The fixture holds the mass, centre and inertia rows and each road wheel's static load share, and a `produced` block that this test fills from
// the checkout it runs in (skelly's commit, skelly-assets' release.json) and from its own bytes (its sha256, which
// is that of the committed file, since it runs as an exact copy). Nothing is done by hand.
//
// Run it again only when toolchain/vehicle-sources.json moves a pin; check out skelly at that commit:
//
//   git -C <skelly> worktree add <scratch>/skelly <pinned commit>
//   cd <scratch>/skelly && git submodule update --init packages/skelly-assets && npm ci && npm run assets:setup
//   cp <darg>/tools/skelly-golden/classic_4x4.test.ts packages/deadvox/test/dargGolden.test.ts
//   cd packages/deadvox && DARG_GOLDEN=<darg>/tools/skelly-golden/classic_4x4_golden.json npx vitest run test/dargGolden.test.ts
//
// and remove the worktree. A change to this file is a new digest in the fixture, so run it again.

import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { assembledVehicle } from '@skelly/engine/internal/core/vehicleBlueprint.ts';
import { assembledBuild, restingLoadShares } from '@skelly/engine/vehicles';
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
  const body = ({ massKg, centreOfMass, inertiaDiagonal }: typeof whole) => ({ massKg, centreOfMass, inertiaDiagonal });
  // skelly's own lever rule over the road wheels: each wheel's share of the weight about the chassis' centre, which is
  // what the springs carry, and about the whole build's, which is what skelly's contact models size their springs by.
  const loadShares = (centre: typeof whole.centreOfMass) => restingLoadShares(car.model.wheels, centre);
  const wheelOrder = car.model.wheels.map(({ fittingId }) => fittingId);
  const chassisShares = loadShares(chassis.centreOfMass);
  const wholeShares = loadShares(whole.centreOfMass);
  const wheels = whole.fittings
    .filter((f) => spinning.has(f.id))
    .map(({ id, massKg, centreOfMass }) => ({
      id,
      massKg,
      centreOfMass,
      chassisLoadShare: chassisShares[wheelOrder.indexOf(id)],
      wholeLoadShare: wholeShares[wheelOrder.indexOf(id)],
    }));

  const skelly = execFileSync('git', ['rev-parse', '--show-toplevel'], { encoding: 'utf8' }).trim();
  const assets = JSON.parse(readFileSync(join(skelly, 'tools/skelly-assets/release.json'), 'utf8'));
  const produced = {
    skelly_repository: 'roobie/skelly',
    skelly_commit: execFileSync('git', ['-C', skelly, 'rev-parse', 'HEAD'], { encoding: 'utf8' }).trim(),
    skelly_assets_repository: assets.repository,
    skelly_assets_tag: assets.tag,
    skelly_assets_commit: assets.commit,
    generator: 'tools/skelly-golden/classic_4x4.test.ts',
    generator_sha256: createHash('sha256').update(readFileSync(fileURLToPath(import.meta.url))).digest('hex'),
  };
  writeFileSync(
    process.env.DARG_GOLDEN!,
    `${JSON.stringify({ produced, whole: body(whole), chassis: body(chassis), wheels }, null, 2)}\n`,
  );
});
