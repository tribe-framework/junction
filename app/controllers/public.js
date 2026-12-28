import Controller from '@ember/controller';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { tracked } from '@glimmer/tracking';

export default class PublicController extends Controller {
  @service lights;

  @tracked isFilling = false;
  @tracked isSent = false;

  @action
  fill() {
    this.isFilling = true;
  }

  @action
  finish() {
    this.isFilling = false;
    this.isSent = true;
  }
}
