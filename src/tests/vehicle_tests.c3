// SPDX-FileCopyrightText: Björn Roberg
// SPDX-License-Identifier: EUPL-1.2

// How a vehicle drives, read from skelly's content: the roles and ratings of a hand-made cart, and the refusals of unsound
// drives and bad ratings in it. The classic 4x4 against what skelly's own drive spike reads at the pin is in `sources-tests`
// (src/sources_tests/driving_tests.c3).
module darg::tests::vehicle_tests;

import darg::sim::assembly;
import darg::sim::content;
import darg::sim::mass;
import darg::sim::vehicle;
import darg::tests::fixtures;
import std::collections::list;
import std::math;

const String CART = "cart";
// The cart's wheels: one box each, a 0.5 m disc 0.2 m wide about its axle.
const mass::Vec3 WHEEL_HALF = { 0.1, 0.25, 0.25 };
const double PART_MASS = 10.0;
const float EXACT = 0.00001f;

// The cart as an assembly: each fitting a 10 kg part at its place, each spinning one a wheel's box.
fn assembly::Assembly cart_assembly(String text, double mass = PART_MASS)
{
	content::Refusal refusal;
	content::Reader reader = { .document = "cart.json", .refusal = &refusal };
	content::Node* root = reader.parse(text)!!;
	content::Node* blueprint = reader.array(root, "", "vehicleBlueprints", 1, 1)!!.items[0];
	assembly::Assembly cart = { .vehicle = assembly::text_of(CART) };
	cart.models.tinit();
	cart.model_boxes.tinit();
	cart.fittings.tinit();
	cart.stowed.tinit();
	cart.boxes.tinit();
	foreach (fitting : reader.array(blueprint, "", "fittings", 1, 64)!!.items)
	{
		mass::Vec3 at = reader.wide_vector(fitting, "", "at")!!;
		bool spin = reader.has(fitting, "spin") && reader.flag(fitting, "", "spin")!!;
		usz first = (usz)cart.boxes.len();
		if (spin) cart.boxes.push({ .min = at - WHEEL_HALF, .max = at + WHEEL_HALF });
		cart.fittings.push(
			{
				.id = assembly::text_of(reader.name(fitting, "", "id")!!),
				.part = assembly::text_of(reader.name(fitting, "", "part")!!),
				.at = at,
				.spin = spin,
				.body = { .mass = mass, .centre = at, .first = first, .count = (usz)cart.boxes.len() - first },
			}
		);
	}
	return cart;
}

// Reads the cart in `text` into `car`, which the caller frees on success.
fn bool read_cart(String text, vehicle::Vehicle* car, content::Refusal* refusal, double mass = PART_MASS)
{
	assembly::Assembly cart = cart_assembly(text, mass);
	return vehicle::read(mem, &cart, text, car, refusal);
}

fn String id_of(vehicle::Vehicle* car, assembly::Assembly* cart, sz fitting) => cart.fittings[fitting].id.str();

fn void the_cart_takes_its_roles_from_its_links() @test
{
	@pool()
	{
		String text = fixtures::cart_text();
		assembly::Assembly cart = cart_assembly(text);
		vehicle::Vehicle car;
		content::Refusal refusal;
		assert(vehicle::read(mem, &cart, text, &car, &refusal), "the cart is refused: %s", refusal.message());
		defer car.free();

		assert(car.wheels.len() == 4, "the cart has %d road wheels", car.wheels.len());
		foreach (&w : car.wheels)
		{
			String id = id_of(&car, &cart, w.fitting);
			bool front = id == "front_left" || id == "front_right";
			assert(math::abs(
				w.radius - (float)WHEEL_HALF.y
			) < EXACT && math::abs(w.width - 2.0f * (float)WHEEL_HALF.x) < EXACT && w.mass == (float)PART_MASS, "%s does not roll on its box's radius and width", id);
			assert(w.steered == front, "%s is not steered exactly when it rests on the steered axle", id);
			assert(w.leg >= 0 && id_of(&car, &cart, car.legs[w.leg].fitting) == (front ? "front_axle" : "rear_axle"), "%s is not driven by its own axle's leg", id);
			vehicle::Brake brake = front ? (vehicle::Brake) { 500.0f, 0.0f } : (vehicle::Brake) { 400.0f, 600.0f };
			assert(math::abs(w.brake.pedal - brake.pedal) < EXACT && math::abs(w.brake.handbrake - brake.handbrake) < EXACT, "%s does not take half its axle's brakes", id);
			assert(w.tyre.longitudinal.friction == 0.9f && w.tyre.lateral.peak_slip == 0.2f, "%s does not grip by its tyre", id);
		}

		// The split shares the drive between the legs, the rear first as the links come.
		assert(car.legs.len() == 2 && math::abs(car.legs[0].share - 0.6f) < EXACT && car.legs[0].final_drive == 5.0f);
		assert(math::abs(car.legs[1].share - 0.4f) < EXACT && car.legs[1].final_drive == 4.0f);
		// The coupled transfer turns its two outputs together.
		assert(car.outputs.len() == 2 && car.outputs[0].coupling == 0 && car.outputs[1].coupling == 0);
		assert(car.outputs[0].legs.count == 1 && car.coupled_legs[car.outputs[0].legs.first] == 0);
		assert(car.outputs[1].legs.count == 1 && car.coupled_legs[car.outputs[1].legs.first] == 1);
		assert(car.low_range == 2.0f, "the low range is %g, the transfer's 2", car.low_range);

		assert(car.engine.idle == 800.0f && car.engine.redline == 4000.0f && car.engine.fuel.str() == "diesel");
		float[<2>] second = car.curve[car.engine.curve.first + 1];
		assert(car.engine.curve.count == 3 && second.x == 2500.0f && second.y == 150.0f);
		assert(car.gearbox.shift == MANUAL && car.gearbox.shift_seconds == 0.2f && car.gearbox.slip_seconds == 1.0f);
		assert(car.gearbox.reverse == 3.5f && car.gearbox.ratios.count == 3 && car.ratios[car.gearbox.ratios.first + 2] == 1.0f);

		assert(car.hangers.len() == 2 && car.bars.len() == 1);
		assert(id_of(&car, &cart, car.bars[0].fitting) == "front_axle" && car.bars[0].stiffness == 5000.0f);
		// Its wheels' axles are 0.3 m up and roll on 0.25 m, so they hang 0.05 m clear of y = 0.
		assert(math::abs(car.standing_height() + 0.05f) < EXACT, "the cart stands %g m up", car.standing_height());
		foreach (&w : car.wheels) assert(w.claims == 1, "%s is claimed by %d suspension parts", id_of(&car, &cart, w.fitting), w.claims);
		List{vehicle::Beam} beams = car.beams(tmem);
		assert(beams.len() == 1 && id_of(&car, &cart, car.hangers[beams[0].hanger].fitting) == "front_axle", "the front axle makes the one beam");
	};
}

// A wheel resting on two suspension parts, skelly's unique claim: neither couples it, so the front axle, left with one wheel of
// its own, makes no beam.
fn void a_wheel_on_two_suspensions_is_coupled_by_neither() @test
{
	@pool()
	{
		String text = fixtures::replaced(fixtures::cart_text(), "[0.6, 0.3, 1], \"supportedBy\": [\"front_axle\"]", "[0.6, 0.3, 1], \"supportedBy\": [\"front_axle\", \"rear_axle\"]");
		assembly::Assembly cart = cart_assembly(text);
		vehicle::Vehicle car;
		content::Refusal refusal;
		assert(vehicle::read(mem, &cart, text, &car, &refusal), "the cart with a wheel on both axles is refused: %s", refusal.message());
		defer car.free();
		foreach (&w : car.wheels)
		{
			if (id_of(&car, &cart, w.fitting) == "front_left") assert(w.claims == 2, "the wheel on both axles is claimed by %d", w.claims);
		}
		assert(car.beams(tmem).len() == 0, "a beam couples a wheel two suspension parts claim");
	};
}

fn void refuses(String name, String from, String to, String mentions) => refuses_in(fixtures::cart_text(), name, from, to, mentions);

fn void refuses_in(String valid, String name, String from, String to, String mentions)
{
	@pool()
	{
		String text = fixtures::replaced(valid, from, to);
		vehicle::Vehicle car;
		content::Refusal refusal;
		bool read = read_cart(text, &car, &refusal);
		if (read) car.free();
		assert(!read, "%s: the cart was read", name);
		assert(refusal.message().contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, refusal.message(), mentions);
	};
}

fn void an_unsound_drive_is_refused() @test
{
	refuses("a drive round a loop", "\"drive\": { \"from\": \"engine\" }", "\"drive\": { \"from\": \"rear_axle\" }", "round a loop");
	refuses("a drive from no fitting", "\"drive\": { \"from\": \"engine\" }", "\"drive\": { \"from\": \"motor\" }", "gearbox].drive.from names motor, which is no other fitting");
	refuses("a drive from itself", "\"drive\": { \"from\": \"engine\" }", "\"drive\": { \"from\": \"gearbox\" }", "gearbox].drive.from names gearbox, which is no other fitting");
	refuses("an output the split does not have", "\"output\": \"front\"", "\"output\": \"middle\"", "must name one of the outputs of transfer");
	refuses("an output of a part with no split", "\"split\": { \"front\": 0.4, \"rear\": 0.6 }, ", "", "which has no split");
	refuses("an output naming a part's own wheels", "\"output\": \"front\"", "\"output\": \"wheels\"", "which is the part's own wheels");
	refuses("a split that does not sum to 1", "\"rear\": 0.6", "\"rear\": 0.7", "split: the shares must sum to 1");
	refuses("a split of one output", "\"split\": { \"front\": 0.4, \"rear\": 0.6 }", "\"split\": { \"front\": 1 }", "split needs at least two outputs");
	refuses("a split share past 1", "\"front\": 0.4", "\"front\": 1.4", "split.front must be from 0 to 1");
	refuses("a split output given twice", "\"front\": 0.4,", "\"front\": 0.4, \"front\": 0.4,", "split.front is given 2 times");
	refuses("a low range only one axle passes", "[\"structure\"] }", "[\"structure\"], \"lowRange\": 3 }", "has a low range, so every driven axle must take its drive through it");
	refuses("an engine reaching no gearbox", "\"gearbox\": {", "\"opening\": {", "the engine's drive reaches no final drive through a gearbox");
}

fn void an_unsound_support_is_refused() @test
{
	refuses(
		"a fitting resting on itself",
		"{ \"id\": \"engine\", \"part\": \"cart_engine\", \"at\": [0, 0.5, 1], \"supportedBy\": [\"body\"] }",
		"{ \"id\": \"engine\", \"part\": \"cart_engine\", \"at\": [0, 0.5, 1], \"supportedBy\": [\"engine\"] }",
		"fittings[engine].supportedBy: the support runs round a cycle, engine -> engine"
	);
	refuses(
		"supports round a cycle of fittings",
		"\"at\": [0, 0.6, 0], \"supportedBy\": []",
		"\"at\": [0, 0.6, 0], \"supportedBy\": [\"transfer\"]",
		"the support runs round a cycle, body -> transfer -> gearbox -> engine -> body"
	);
	refuses("a support that is no fitting", "\"at\": [0, 0.6, 0], \"supportedBy\": []", "\"at\": [0, 0.6, 0], \"supportedBy\": [\"roof\"]", "supportedBy names roof, which is no fitting");
	refuses("a support that is no id", "\"at\": [0, 0.6, 0], \"supportedBy\": []", "\"at\": [0, 0.6, 0], \"supportedBy\": [3]", "supportedBy must hold fitting ids");
}

fn void bad_ratings_are_refused() @test
{
	refuses("gear ratios that rise", "[3, 2, 1]", "[3, 4, 1]", "gearbox.ratios[1]: ratios must fall");
	refuses("a gear of no ratio", "[3, 2, 1]", "[3, 2, 0]", "gearbox.ratios[2] must be greater than 0");
	refuses("no gears", "[3, 2, 1]", "[]", "gearbox.ratios needs at least one gear");
	refuses("a gearbox that shifts neither way", "\"shift\": \"manual\"", "\"shift\": \"clutchless\"", "gearbox.shift must be manual or automatic");
	refuses("a torque curve that starts above idle", "[[800, 100]", "[[900, 100]", "torqueCurve must span idleRevs to redlineRevs");
	refuses("a torque curve of revs that fall", "[2500, 150]", "[700, 150]", "torqueCurve[1]: revs must rise");
	refuses("a torque curve of one point", "[[800, 100], [2500, 150], [4000, 120]]", "[[800, 100]]", "torqueCurve needs at least two points");
	refuses("a torque point of three numbers", "[2500, 150]", "[2500, 150, 1]", "torqueCurve[1] must have 2 numbers");
	refuses("an engine that idles above its redline", "\"idleRevs\": 800", "\"idleRevs\": 4800", "idleRevs must be below redlineRevs");
	refuses("an unknown rating", "\"finalDrive\": 4,", "\"finalDrive\": 4, \"diffLock\": true,", "items[cart_front_axle].vehicle.diffLock is not a known key");
	refuses("an unknown rating key", "\"finalDrive\": 5,", "\"finalDrive\": 5, \"locker\": true,", "vehicle.locker is not a known key");
	refuses("a rating given twice", "\"finalDrive\": 5,", "\"finalDrive\": 5, \"finalDrive\": 6,", "vehicle.finalDrive is given 2 times");
	refuses("an unknown key of a brake", "\"torqueNewtonMetres\": 1000", "\"torqueNewtonMetres\": 1000, \"abs\": true", "brake.abs is not a known key");
	refuses("a tyre axis that does not grip", "\"friction\": 0.9", "\"friction\": 0", "tyre.longitudinal.friction must be greater than 0");
	refuses("an unknown suspension", "\"kind\": \"solid\"", "\"kind\": \"coil\"", "suspension.kind must be solid or bogie");
	refuses("a solid axle with no track", "\"springTrackMetres\": 0.8", "\"springTrackMetres\": 0", "suspension.springTrackMetres must be greater than 0");
	refuses("capabilities that are no names", "\"capabilities\": [\"power\"]", "\"capabilities\": [3]", "capabilities must hold names");
	refuses("an item whose ratings are no object", "\"vehicle\": { \"capabilities\": [\"structure\"] }", "\"vehicle\": 3", "items[cart_shaft].vehicle must be an object");
}

fn void an_undrivable_part_is_refused() @test
{
	refuses("a tracked part", "[\"wheel\"]", "[\"wheel\", \"track\"]", "capabilities names track");
	refuses("wheels that do not spin", "\"spin\": true", "\"spin\": false", "spin must be given exactly where the part is a wheel");
	refuses("a wheel with no tyre", "\"tyre\": {", "\"opening\": {", "part cart_wheel is a wheel with no tyre");
	refuses("a cart without an engine", "\"engine\": {", "\"engineVoice\": {", "no part has an engine");
	refuses("a part the registry lacks", "\"part\": \"cart_shaft\"", "\"part\": \"cart_cog\"", "items has no cart_cog");
	String unspun = fixtures::cart_text();
	for (usz wheel = 0; wheel < 4; wheel++) unspun = fixtures::replaced(unspun, "\"spin\": true", "\"spin\": false");
	refuses_in(unspun, "a cart with no road wheels", "[\"wheel\"]", "[\"structure\"]", "no part is a road wheel");
}

// A lookup finds the first of two keys, so the second would be read by nothing and could say anything: a registry that gives
// the id it is asked for, or a member it reads, twice is refused whichever of the two is the one asked for.
fn void a_key_given_twice_is_refused_where_it_is_looked_up() @test
{
	refuses("a fitting whose second id is the one asked for", "{ \"id\": \"engine\", \"part\"", "{ \"id\": \"ghost\", \"id\": \"engine\", \"part\"", "fittings[].id is given 2 times");
	refuses("an item whose second id is the one asked for", "{ \"id\": \"cart_engine\", \"vehicle\"", "{ \"id\": \"ghost\", \"id\": \"cart_engine\", \"vehicle\"", "items[].id is given 2 times");
	refuses("a blueprint whose second id is the one asked for", "\"id\": \"cart\",", "\"id\": \"other\", \"id\": \"cart\",", "vehicleBlueprints[].id is given 2 times");
	refuses(
		"a fitting with two drives",
		"\"drive\": { \"from\": \"engine\" }",
		"\"drive\": { \"from\": \"engine\" }, \"drive\": { \"from\": \"rear_axle\" }",
		"fittings[gearbox].drive is given 2 times"
	);
	refuses("a fitting with two supports", "\"supportedBy\": [\"engine\"]", "\"supportedBy\": [\"engine\"], \"supportedBy\": [\"body\"]", "fittings[gearbox].supportedBy is given 2 times");
	refuses("a fitting of a key unknown", "\"supportedBy\": [\"engine\"]", "\"supportedBy\": [\"engine\"], \"carries\": 3", "fittings[gearbox].carries is not a known key");
	refuses(
		"an item with two ratings",
		"{ \"id\": \"cart_shaft\", \"vehicle\": { \"capabilities\": [\"structure\"] }",
		"{ \"id\": \"cart_shaft\", \"vehicle\": { \"capabilities\": [\"structure\"] }, \"vehicle\": { \"capabilities\": [\"wheel\"] }",
		"items[cart_shaft].vehicle is given 2 times"
	);
}

// Skelly's support cycle is spelled out in the refusal, which has a message of a fixed length: a cycle of long ids is cut
// short, and the fitting and key it names stay whole.
fn void a_long_support_cycle_is_refused_by_name() @test
{
	@pool()
	{
		usz count = 24;
		DString text;
		text.tinit();
		text.append("{ \"items\": [ { \"id\": \"cart_body\" } ], \"vehicleBlueprints\": [ { \"id\": \"cart\", \"fittings\": [");
		for (usz i = 0; i < count; i++)
		{
			if (i > 0) text.append(", ");
			text.appendf("{ \"id\": \"%s\", \"part\": \"cart_body\", \"at\": [0, 0, 0], \"supportedBy\": [\"%s\"] }", ring_id(i), ring_id((i + 1) % count));
		}
		text.append("] } ] }");
		vehicle::Vehicle car;
		content::Refusal refusal;
		bool read = read_cart(text.str_view(), &car, &refusal);
		if (read) car.free();
		assert(!read, "the ring of fittings was read");
		String message = refusal.message();
		assert(message.contains(string::tformat("fittings[%s].supportedBy: the support runs round a cycle, %s", ring_id(0), ring_id(0))), "refused with '%s'", message);
		assert(message.contains("..."), "the cycle's end is not marked cut in '%s'", message);
	};
}

// A vehicle of wheels at the given places and nothing else: what the load shares are asked of.
fn vehicle::Vehicle wheels_at(float[<3>][] axles)
{
	vehicle::Vehicle car;
	car.wheels.tinit();
	foreach (axle : axles) car.wheels.push({ .axle = axle });
	return car;
}

fn void refuses_shares(String name, float[<3>][] axles, float[<3>] centre, float least, String mentions)
{
	vehicle::Vehicle car = wheels_at(axles);
	List{float} shares;
	content::Refusal refusal;
	assert(!car.static_load_shares(tmem, centre, least, &shares, &refusal), "%s: the shares were handed over", name);
	assert(refusal.message().contains(mentions), "%s: refused with '%s', which does not mention '%s'", name, refusal.message(), mentions);
}

// The lever rule divides by the wheels' spread: wheels that all but coincide, however they got there, are refused by name
// instead of becoming an infinite lever or a total of nothing, and what is handed over always sums to 1.
fn void load_shares_are_refused_unless_they_are_sound() @test
{
	@pool()
	{
		refuses_shares("wheels a hair apart", { { 0.6, 0.3, 2e-19 }, { -0.6, 0.3, 2e-19 }, { 0.6, 0.3, -2e-19 }, { -0.6, 0.3, -2e-19 } }, { 0.0, 0.0, 100.0 }, 0.02, "must span at least");
		float[<3>][10] row;
		foreach (i, &axle : row) *axle = { (float)i - 4.5f, 0.3, 1.0 };
		refuses_shares("wheels in one line across", &row, { 0.0, 0.0, 2.0 }, 0.0, "must span at least");
		float[<3>][4] cart = { { 0.6, 0.3, 1 }, { -0.6, 0.3, 1 }, { 0.6, 0.3, -1 }, { -0.6, 0.3, -1 } };
		float nothing = 0.0f;
		refuses_shares("a centre that is no number", &cart, { 0.0, 0.0, nothing / nothing }, 0.02, "need a finite centre");
		refuses_shares("a least share of the whole weight", &cart, { 0.0, 0.0, 0.0 }, 1.0, "need a finite centre");
		// A centre so far off that cancellation erases every weight: the shares have nothing to be a fraction of.
		float[<3>][2] diagonal = { { -1, 0, -1 }, { 1, 0, 1 } };
		refuses_shares("a centre that cancels every weight", &diagonal, { 1e20, 0.0, -1e20 }, 0.0, "do not add up to a weight");

		// Six equal shares of 1/6 are floats whose double sum strays from 1 by 3e-8: accepted, as it is the floats that are held.
		float[<3>][6] six = { { -1, 0, 1 }, { 0, 0, 1 }, { 1, 0, 1 }, { -1, 0, -1 }, { 0, 0, -1 }, { 1, 0, -1 } };
		vehicle::Vehicle six_wheeled = wheels_at(&six);
		List{float} sixths;
		content::Refusal six_refusal;
		assert(six_wheeled.static_load_shares(tmem, { 0.0, 0.0, 0.0 }, 0.0, &sixths, &six_refusal), "six wheels: %s", six_refusal.message());
		assert(sixths.len() == 6, "six wheels give %d shares", sixths.len());
		double sixths_sum;
		foreach (share : sixths) sixths_sum += (double)share;
		assert(math::abs(sixths_sum - 1.0) > 1e-9 && math::abs(sixths_sum - 1.0) < 1e-6, "the six floats sum to %.10f", sixths_sum);

		// The same wheels with a centre anywhere finite give shares that are each within 0 to 1 and sum to 1.
		vehicle::Vehicle car = wheels_at(&cart);
		float[3] heights = { 0.0, 1.0, 1000.0 };
		foreach (z : heights)
		{
			List{float} shares;
			content::Refusal refusal;
			assert(car.static_load_shares(tmem, { 0.0, 0.0, z }, 0.0, &shares, &refusal), "a centre at z %g: %s", z, refusal.message());
			float sum;
			foreach (share : shares)
			{
				assert(share >= 0.0f && share <= 1.0f, "a share of %g at z %g", share, z);
				sum += share;
			}
			assert(math::abs(sum - 1.0f) < EXACT, "the shares sum to %g at z %g", sum, z);
		}
	};
}

// 60 characters, each different from the next fitting's.
fn String ring_id(usz i) => string::tformat("ring%d_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx", i)[:60];

// What leaves a float is refused where it is read, not published as an infinity or a zero.
fn void a_wheel_or_a_rating_beyond_float_is_refused() @test
{
	refuses("a wheel placed beyond float", "\"at\": [0.6, 0.3, 1]", "\"at\": [0.6, 0.3, 1e39]", "z is out of range");
	// Each of these places passes narrowing, but the beam's pivot (a sum) and the load shares' spread (a square) would not.
	refuses("front wheels placed where their sum overflows float", "\"at\": [0.6, 0.3, 1]", "\"at\": [0.6, 0.3, 2e38]", "a wheel must stand within");
	refuses("a wheel placed beyond the supported extent", "\"at\": [0.6, 0.3, 1]", "\"at\": [0.6, 0.3, 200000]", "a wheel must stand within");
	String far_front = fixtures::replaced(fixtures::cart_text(), "\"at\": [0.6, 0.3, 1]", "\"at\": [0.6, 0.3, 2e38]");
	refuses_in(far_front, "both front wheels placed where their sum overflows float", "\"at\": [-0.6, 0.3, 1]", "\"at\": [-0.6, 0.3, 2e38]", "a wheel must stand within");
	refuses("a wheel placed so far that its box has no width", "\"at\": [0.6, 0.3, 1]", "\"at\": [1e30, 0.3, 1]", "must each be positive in float");

	@pool()
	{
		String text = fixtures::cart_text();
		vehicle::Vehicle car;
		content::Refusal refusal;
		double[3] masses = { 1e300, 1e-50, 0.0 };
		foreach (mass : masses)
		{
			bool read = read_cart(text, &car, &refusal, mass);
			if (read) car.free();
			assert(!read, "a wheel of mass %g was read", mass);
			assert(refusal.message().contains(mass > 1.0 ? "mass is out of range" : "must each be positive in float"), "mass %g: refused with '%s'", mass, refusal.message());
		}
	};

	// Two low ranges that each fit multiply out of float, or into nothing.
	String huge = fixtures::replaced(fixtures::cart_text(), "\"capabilities\": [\"transmission\"], \"gearbox\"", "\"capabilities\": [\"transmission\"], \"lowRange\": 3e38, \"gearbox\"");
	refuses_in(huge, "low ranges that multiply beyond float", "\"lowRange\": 2", "\"lowRange\": 3e38", "the low ranges compound out of range");
	String tiny = fixtures::replaced(fixtures::cart_text(), "\"capabilities\": [\"transmission\"], \"gearbox\"", "\"capabilities\": [\"transmission\"], \"lowRange\": 1e-30, \"gearbox\"");
	refuses_in(tiny, "low ranges that multiply into nothing", "\"lowRange\": 2", "\"lowRange\": 1e-30", "the low ranges compound out of range");

	// A wheel on two braking parts takes the sum of what each gives it.
	String brakes = fixtures::cart_text();
	brakes = fixtures::replaced(brakes, "\"torqueNewtonMetres\": 1000", "\"torqueNewtonMetres\": 3.4e38");
	brakes = fixtures::replaced(brakes, "\"torqueNewtonMetres\": 800", "\"torqueNewtonMetres\": 3.4e38");
	brakes = fixtures::replaced(brakes, "\"at\": [-0.6, 0.3, 1], \"supportedBy\": [\"front_axle\"]", "\"at\": [-0.6, 0.3, 1], \"supportedBy\": [\"body\"]");
	refuses_in(
		brakes,
		"brakes that add up beyond float",
		"\"at\": [0.6, 0.3, 1], \"supportedBy\": [\"front_axle\"]",
		"\"at\": [0.6, 0.3, 1], \"supportedBy\": [\"front_axle\", \"rear_axle\"]",
		"the brakes at the wheel add up out of range"
	);
}
