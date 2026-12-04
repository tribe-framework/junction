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
        border-0 pt-6 mt-5 pb-5 mb-0"
    >

      <div class="container">
        <div class="row">
          <div class="col-md small my-2">
            <Attribution @index={{@index}} />
          </div>

          <div
            class="col-md small my-2 d-flex align-items-start justify-content-lg-end justify-content-center"
            {{didInsert this.versions.load}}
          >
            <a
              href="#"
              data-bs-toggle="modal"
              data-bs-target="#versionUpgradesModal"
              title="Version upgrades"
              class="text-decoration-none font-monospace opacity-75 text-{{if
                  @index
                  'light'
                  this.colormodes.inverseMode
                }}"
            ><i class="fa-solid fa-circle-up me-1"></i>Junction
              {{if this.versions.junction this.versions.junction "unknown"}}
              · Tribe
              {{if this.versions.framework this.versions.framework "unknown"}}
              · Tribe core
              {{if this.versions.tribe this.versions.tribe "unknown"}}</a>
          </div>
        </div>
      </div>
    </footer>
  </template>
}
