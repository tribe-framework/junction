import Service from '@ember/service';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';

export default class TaskService extends Service {
  @tracked text = '';

  @action
  submit() {}
}
