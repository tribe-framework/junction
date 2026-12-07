import Component from '@glimmer/component';
import { service } from '@ember/service';
import Flame from './logo/flame.gjs';

export default class AttributionComponent extends Component {
  @service colormodes;

  yearNow = new Date().getFullYear();

  <template>
    <div
      class="d-flex flex-wrap align-items-center justify-content-center justify-content-lg-start column-gap-4 row-gap-2"
    >
      <div class="d-flex align-items-center">
        <span class="d-inline-block" style="transform: scaleX(-1);">&copy;</span>
        <span class="ms-1">2019 - {{this.yearNow}}</span>
      </div>
      <div class="d-flex align-items-center">
        <span class="me-2">Built with</span>
        <i class="fa-solid fa-heart text-danger"></i>
        <span class="mx-2">by</span>
        <div class="d-flex align-items-center mt-n1">
          <a
            href="https://tribe-framework.org"
            target="_blank"
            rel="noopener noreferrer"
          ><Flame
              @width="22"
              @color="var(--bs-{{if @index 'light' this.colormodes.inverseMode}})"
            /></a>
        </div>
      </div>
    </div>
  </template>
}