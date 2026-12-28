import Controller from '@ember/controller';
import { action } from '@ember/object';
import { service } from '@ember/service';

export default class AuthController extends Controller {
  @service auth;

  @action
  submit(event) {
    event.preventDefault();
    this.auth.submitPassword();
  }
}
