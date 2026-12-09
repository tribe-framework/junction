import Component from '@glimmer/component';
import { service } from '@ember/service';
import didInsert from '../modifiers/did-insert.js';
import Attribution from './attribution.gjs';

export default class FooterComponent extends Component {
  @service colormodes;
  @service versions;

  <template>
    <footer
      class="mt-auto text-{{if @index 'light' this.colormodes.inverseMode}}
        bg-{{if @index 'black' this.colormodes.mode}}
        border-top py-4 mt-5 mb-0"
      style="border-color: color-mix(in srgb, currentColor 15%, transparent) !important;"
    >
      <div class="container">
        <div
          class="d-flex flex-column flex-lg-row align-items-center justify-content-between gap-3 small"
        >
          <Attribution @index={{@index}} />

          <div
            class="d-flex align-items-center column-gap-4"
            {{didInsert this.versions.load}}
          >
            <a
              href="https://github.com/tribe-framework"
              target="_blank"
              rel="noopener noreferrer"
              aria-label="GitHub"
              class="text-reset text-decoration-none opacity-75"
            ><i class="fa-brands fa-github fs-5"></i></a>
            <a
              href="#"
              data-bs-toggle="modal"
              data-bs-target="#docsModal"
              title="Docs"
              class="text-reset text-decoration-none font-monospace opacity-50"
            ><i class="fa-solid fa-book me-1"></i>Docs</a>
            <a
              href="#"
              data-bs-toggle="modal"
              data-bs-target="#versionUpgradesModal"
              title="Version upgrades"
              class="text-reset text-decoration-none font-monospace opacity-50"
            ><i class="fa-solid fa-layer-group me-1"></i>Versions</a>
          </div>
        </div>
      </div>
    </footer>
  </template>
}