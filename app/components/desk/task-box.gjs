import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { on } from '@ember/modifier';

export default class TaskBoxComponent extends Component {
  @service task;

  @action
  update(event) {
    this.task.text = event.target.value;
  }

  @action
  submitOnEnter(event) {
    if (event.key !== 'Enter' || event.shiftKey || event.isComposing) return;
    event.preventDefault();
    this.task.submit(this.task.text);
  }

  @action
  submit(event) {
    event.preventDefault();
    this.task.submit(this.task.text);
  }

  <template>
    <form class="ask ask-task" {{on "submit" this.submit}}>
      <label class="visually-hidden" for="task">Describe a task to execute</label>
      <textarea
        id="task"
        class="ask-input"
        rows="2"
        placeholder="Describe a task to execute..."
        value={{this.task.text}}
        {{on "input" this.update}}
        {{on "keydown" this.submitOnEnter}}
      ></textarea>
      <button type="submit" class="button button-square" aria-label="Send">
        <svg
          aria-hidden="true"
          width="20"
          height="20"
          viewBox="0 0 20 20"
          fill="none"
          stroke="currentColor"
          stroke-width="2"
        ><path d="M10 17V3M4 9l6-6 6 6"></path></svg>
      </button>
    </form>
  </template>
}
