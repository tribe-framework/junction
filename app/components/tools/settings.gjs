import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';
import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import { tracked } from '@glimmer/tracking';
import ENV from 'junction/config/environment';
import AsyncButton from '../ui/async-button.gjs';
import Toggle from '../ui/toggle.gjs';
import TrayPage from '../tray/page.gjs';
import Setting from '../tray/setting.gjs';

export default class SettingsComponent extends Component {
  @service track;
  @service tray;
  @service types;

  @tracked name = this.types.webapp.name ?? '';
  @tracked description = this.types.webapp.description ?? '';
  @tracked keepsDeleted = this.types.webapp.soft_delete_records === true;
  @tracked blocksPublic =
    this.types.webapp.block_read_access_without_apikey === true;

  isHosted = ENV.JUNCTION_SLUG !== 'junction';

  get trash() {
    return this.types.json.modules.deleted_record;
  }

  @action
  update(key, event) {
    this[key] = event.target.value;
  }

  @action
  set(key, value) {
    this[key] = value;
  }

  @action
  async save() {
    await this.types.update('webapp', {
      name: this.name,
      description: this.description,
      soft_delete_records: this.keepsDeleted,
      block_read_access_without_apikey: this.blocksPublic,
    });
    this.tray.markSaved();
    this.tray.back();
  }

  <template>
    <TrayPage @kind="Project" @title="Settings" @isGuarded={{true}}>
      <:default>
        <Setting @for="setting-name" @name="Name">
          <input
            id="setting-name"
            type="text"
            class="field"
            disabled={{this.isHosted}}
            value={{this.name}}
            {{on "input" (fn this.update "name")}}
          />
          {{#if this.isHosted}}
            <a
              class="muted"
              href="https://junction.express/junctions"
              target="_blank"
              rel="noopener noreferrer"
            >Change the name on junction.express</a>
          {{/if}}
        </Setting>
        <Setting @for="setting-description" @name="Description">
          <textarea
            id="setting-description"
            class="field"
            rows="3"
            {{on "input" (fn this.update "description")}}
          >{{this.description}}</textarea>
        </Setting>
        <Setting
          @for="setting-soft-delete"
          @name="Keep deleted objects"
          @help="A deleted object moves to the trash and can be restored."
        >
          <Toggle
            id="setting-soft-delete"
            @value={{this.keepsDeleted}}
            @onToggle={{fn this.set "keepsDeleted"}}
          />
        </Setting>
        <Setting
          @for="setting-block"
          @name="Require an API key to read"
          @help="Blocks public access to every API call."
        >
          <Toggle
            id="setting-block"
            @value={{this.blocksPublic}}
            @onToggle={{fn this.set "blocksPublic"}}
          />
        </Setting>
        {{#if this.trash}}
          <LinkTo
            @route="desk.track.index"
            @model="deleted_record"
            class="row row-line"
          >
            <span class="row-title">Deleted objects</span>
            <span class="muted">{{this.track.count this.trash}}</span>
          </LinkTo>
        {{/if}}
      </:default>
      <:foot>
        <AsyncButton class="button" @onClick={{this.save}}>Save</AsyncButton>
      </:foot>
    </TrayPage>
  </template>
}
