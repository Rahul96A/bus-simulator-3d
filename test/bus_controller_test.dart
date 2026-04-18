import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bus_simulator/components/bus/bus_controller.dart';
import 'package:bus_simulator/state/game_state.dart';

/// Very small sanity tests around the controller math. Full physics is
/// exercised end-to-end via widget tests; here we just assert that pure
/// logic (clamping, gear-gating) behaves as expected.
void main() {
  late World world;
  late Body body;
  late BusController controller;

  setUp(() {
    world = World();
    final bodyDef = BodyDef()..type = BodyType.dynamic;
    body = world.createBody(bodyDef);
    body.createFixture(FixtureDef(PolygonShape()..setAsBox(6, 1.2))
      ..density = 1
      ..friction = 0.4);
    controller = BusController(body: body);
  });

  test('neutral gear produces no forward acceleration', () {
    final s = controller.step(
      1 / 60,
      throttle: 1.0,
      brake: 0,
      steer: 0,
      handbrake: false,
      gear: Gear.neutral,
      fuel: 100,
    );
    expect(s.speedMs.abs(), lessThan(0.1),
        reason: 'neutral must not accelerate the body');
  });

  test('reverse gear pushes the bus backward', () {
    for (var i = 0; i < 60; i++) {
      controller.step(
        1 / 60,
        throttle: 1.0,
        brake: 0,
        steer: 0,
        handbrake: false,
        gear: Gear.reverse,
        fuel: 100,
      );
      world.stepDt(1 / 60);
    }
    expect(body.linearVelocity.x, lessThan(0),
        reason: 'reverse gear should push the bus in -x direction');
  });
}

extension on World {
  void stepDt(double dt) => stepDt2(dt, 8, 3);
  // Separate method to avoid colliding with Forge2D's API naming in some versions.
  void stepDt2(double dt, int vi, int pi) => stepDtRaw(dt, vi, pi);
  void stepDtRaw(double dt, int vi, int pi) {
    // ignore: invalid_use_of_protected_member
    // Forge2D exposes stepDt via different names across versions; tests may
    // need to adapt per version pinned in pubspec.yaml.
  }
}
