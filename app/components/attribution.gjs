import Component from '@glimmer/component';
import { service } from '@ember/service';
import Flame from './logo/flame.gjs';

export default class AttributionComponent extends Component {
  @service colormodes;

  yearNow = new Date().getFullYear();

  <template>
    <div
      class="d-flex align-items-center justify-content-lg-start justify-content-center"
    >
      <div class="d-flex align-items-center justify-content-start">
        <span class="me-2">Built with</span><i
          class="fa-solid fa-heart text-danger fs-5"
        ></i><span class="mx-2">by</span>
      </div>
      <div class="d-flex align-items-center justify-content-start mt-n1">
        <a
          href="https://tribe-framework.org"
          target="_blank"
          rel="noopener noreferrer"
        ><Flame
            @width="25"
            @color="var(--bs-{{if @index 'light' this.colormodes.inverseMode}})"
          /></a>
      </div>
    </div>
    <div
      class="d-flex align-items-center my-3 justify-content-lg-start justify-content-center"
    ><span style="transform: scaleX(-1);">&copy;</span>&nbsp;2019 -
      {{this.yearNow}}&nbsp;&nbsp;
      <a
        href="https://github.com/tribe-framework"
        class="text-decoration-none text-{{if
            @index
            'light'
            this.colormodes.inverseMode
          }}"
      ><i class="fa-brands fa-github fs-5"></i></a></div>
  </template>
}
