# Development Guide

## Project

Home Assistant custom card that renders a Zigbee2MQTT network map as an interactive force-directed graph. Ships as one module file, `zigbee2mqtt-networkmap.js`.

## Commands

```bash
yarn serve    # Dev server with HMR at http://localhost:8080 (mock HA state, no real HA needed)
yarn build    # Card bundle + demo page -> dist/
yarn lint     # ESLint with auto-fix
```

## Layout

- `src/zigbee2mqtt-networkmap.js`: entry point. Wraps the Vue component with `defineCustomElement()`, adds `setConfig()`, registers `<zigbee2mqtt-networkmap>`.
- `src/components/Zigbee2mqttNetworkmap.vue`: the whole card.
- Dev and demo only, never bundled into the card: `src/main.js` (mock HA state, loaded by `index.html`), `src/ha-card.js` and `src/ha-button.js` (LitElement stand-ins for the real HA components). All three ship in the demo page deployed to GitHub Pages.

## Build

Two stages, configured in `vite.config.js` and `vite.config.demo.js`.

1. Card bundle `dist/zigbee2mqtt-networkmap.js`, self-contained (Vue, d3-force, vue3-d3-network). This stage empties `dist`.
2. Demo page `dist/index.html` plus its hashed assets, with the card import externalized. This stage keeps `emptyOutDir: false`, so it must run second.

CI builds with Nix (`default.nix`). Tags publish a GitHub release and deploy to GitHub Pages.

## Constraints

Keep these in mind when editing.

- `hass` and `config` stay props. `defineCustomElement` turns them into property accessors, which is how HA state updates reach Vue reactivity.
- The `hass` watcher keeps `immediate: true`. Otherwise it misses the Vue app that `defineCustomElement` re-creates on DOM reconnection (tab switch).
- The `hass` watcher deep-compares attributes with `JSON.stringify` before calling `update()`. HA hands back a new `attributes` object whenever the entity state changes, even when the content is identical, so the reference check used for `state` is not enough. The attributes come from MQTT JSON, so `JSON.stringify` is sufficient. Do not reduce this to a reference comparison.
- `initialized` resets to `false` on that same reconnection, so `update()` can publish the MQTT refresh request again. It only does so while the sensor has no `nodes` attribute. Check this before adding any caching or rate limit.
- `<v-style>` stays outside `<ha-card>`. Otherwise its CSS lands in `ha-card`'s own shadow root.
- Both build configs alias `vue` to `vue/dist/vue.runtime.esm-bundler.js`, so the built card has no template compiler. `yarn serve` does not apply that alias, so anything that needs runtime template compilation works in dev and fails in the bundle. Keep templates in `.vue` files.
- `merge()` keeps object references, so d3-force node positions survive a data refresh.
- Labels ignore `_svgAttrs`, so `applyHighlight()` matches them by DOM order and depends on render order matching `nodes` / `links`.

## Data flow

Zigbee2MQTT MQTT -> HA sensor attributes `{ nodes, links }` -> `transform()` -> `merge()` -> `<d3-network>` (vue3-d3-network) renders the SVG graph.
