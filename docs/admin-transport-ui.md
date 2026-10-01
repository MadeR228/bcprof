# Administrator transport interface

The Transport page uses the same Trips / Buses tabs on desktop and mobile.
Trips can be filtered by status and searched by route, workplace, shift, driver,
bus and date. Desktop cards have equal heights; phone cards use a single column.

The bus editor lets the administrator enter the vehicle type as free text,
along with its name, capacity and active status. Registration plates remain hidden.

The trip editor offers searchable route, shift, driver and vehicle selectors.
Driver choices remain restricted to active drivers assigned to the selected route.
Selecting another route clears the shift and stop-time overrides. Overnight shift
end times and per-trip stop arrival overrides retain their existing behavior.
Save errors are shown inside the form; the footer stays visible while scrolling.

## Passenger preview

`GET /api/driver-assignments/passenger-preview` is administrator-only and read-only.
Required query fields: `routeId`, `shiftTypeId`, `shiftWorkDate`, `transportDirection`.
The response uses the existing `{ items: TransportPassenger[] }` contract and the
same schedule/absence/boarding-route rules as a saved trip's passenger list.
It never creates a trip or changes employee assignments.

The editor reloads the preview when its route, shift, shift date or direction
changes. Outdated responses are discarded. The passenger search matches names,
usernames, phones and addresses locally; it filters the preview, not the actual
passenger assignments. The total count is preserved while searching, and the
editor warns when the selected bus has fewer seats than passengers.

No database migration is needed. Deploy the API together with the updated
Flutter app so the preview endpoint is available.
