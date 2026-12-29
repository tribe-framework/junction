import Service, { service } from '@ember/service';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';

const COOKIE = 'junction_dim';

export default class LightsService extends Service {
  @service cookies;

  @tracked isDim = this.cookies.getCookie(COOKIE) === 'true';

  @action
  toggle() {
    this.isDim = !this.isDim;
    this.cookies.setCookie(COOKIE, this.isDim);
    this.apply();
  }

  apply(isDim = this.isDim) {
    const { dataset } = document.documentElement;
    dataset.view = isDim ? 'dim' : 'lights-on';
    dataset.bsTheme = isDim ? 'dark' : 'light';
  }
}
