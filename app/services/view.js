import Service, { service } from '@ember/service';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';

const COOKIE = 'junction_old_view';

export default class ViewService extends Service {
  @service cookies;

  @tracked isOld = this.cookies.getCookie(COOKIE) === 'true';

  @action
  toggle() {
    this.isOld = !this.isOld;
    this.cookies.setCookie(COOKIE, this.isOld);
  }
}
