# rustys-wax

Secure vehicle wax kit system rebuilt from the ground up for Eternium Live.

Players can apply one of three wax kit tiers to a nearby vehicle. Wax is only consumed after the server validates the wax session, vehicle, item, distance, cooldown, and optional group permission. While wax is active, clients keep the vehicle clean by resetting dirt and washing decals at a throttled interval.

## Features

- Three configurable wax kit tiers
- Qbox usable item registration
- ox_inventory item validation and removal
- ox_target global vehicle interaction
- ox_lib context menu, progress circle, skill check, callbacks, and notifications
- Server-issued pending wax sessions
- Server-side distance, item, entity, cooldown, group, and state validation
- Entity state bag marker for active wax data
- No SQL or custom NUI required

## Dependencies

- `qbx_core`
- `ox_lib`
- `ox_target`
- `ox_inventory`

## Install

1. Place `rustys-wax` in your resources folder.
2. Confirm the wax items from `inventory/items.lua` exist in `ox_inventory/data/items.lua`.
   - Eternium Live already has `car_wax_low`, `car_wax_medium`, and `car_wax_high`.
3. Confirm the wax images from `images/` exist in `ox_inventory/web/images/`.
   - Eternium Live already has the matching images.
4. Ensure dependencies start before this resource.
5. Add the ensure line below to `server.cfg`.

```cfg
ensure rustys-wax
```

## Recommended Ensure Order

```cfg
ensure oxmysql
ensure ox_lib
ensure qbx_core
ensure ox_target
ensure ox_inventory
ensure rustys-wax
```

## Configuration

Edit `shared/config.lua`.

Default wax kit tiers:

- Basic: 30 minutes
- Premium: 1 hour
- Ceramic: 2 hours

Useful config options:

- `Config.Target.enabled`: enables vehicle target interaction.
- `Config.Command.enabled`: enables `/waxvehicle`.
- `Config.Apply.requireGroup`: restricts wax use to configured Qbox groups.
- `Config.Apply.groups`: group/grade filter used when restriction is enabled.
- `Config.Apply.maxDistance`: server-side max distance from player to vehicle.
- `Config.Apply.requestCooldown`: throttles repeated start requests.
- `Config.Apply.successCooldown`: cooldown after successfully waxing a vehicle.
- `Config.Protection.cleanInterval`: client clean enforcement interval.
- `Config.Protection.cleanupInterval`: server cleanup interval.

## Usage

Players can:

- Use a wax kit item while standing near a vehicle.
- Target a vehicle with `ox_target` and choose `Apply Wax Kit`.
- Use `/waxvehicle` near a vehicle if the command is enabled.

The wax item is removed only after the client completes the ox_lib progress/skill flow and the server revalidates the action.

## Security Notes

- Client-side progress and skill checks are treated only as a request gate.
- The server validates the player, vehicle entity, distance, item, group permission, cooldown, and pending session before removing an item or applying wax.
- No direct client event grants wax state or removes inventory.
- No webhooks, secrets, SQL, or hidden external calls are included.

## Migration From `et_carwax`

- Old resource name: `et_carwax`
- New resource name: `rustys-wax`
- Old event prefix: `et_carwax`
- New event prefix: `rustys_wax`
- Items remain: `car_wax_low`, `car_wax_medium`, `car_wax_high`

Remove or stop `et_carwax` before ensuring `rustys-wax` to avoid duplicate wax target options.
