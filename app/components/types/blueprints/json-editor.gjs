import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { tracked } from "@glimmer/tracking";
import { Modal } from "bootstrap";
import { Input, Textarea } from "@ember/component";
import { on } from "@ember/modifier";
import { BLUEPRINT_GUIDE_URL } from "../../../services/blueprints.js";

export default class TypesBlueprintsJsonEditorComponent extends Component {
  @service blueprints;
  @service colormodes;
  @tracked title = "";
  @tracked json = "";
  @tracked error = "";
  @tracked saving = false;

  guideUrl = BLUEPRINT_GUIDE_URL;

  @action
  async save() {
    this.error = "";
    this.saving = true;

    try {
      await this.blueprints.saveExternalBlueprint(this.title.trim(), this.json);
      this.title = "";
      this.json = "";
      Modal.getOrCreateInstance("#pasteBlueprintModal").hide();
    } catch (error) {
      this.error = error.message;
    } finally {
      this.saving = false;
    }
  }

  @action
  async copyGuideUrl() {
    await navigator.clipboard.writeText(this.guideUrl);
  }

  <template>
    <div
      class="modal fade"
      id="pasteBlueprintModal"
      tabindex="-1"
      aria-labelledby="pasteBlueprintModalLabel"
      aria-hidden="true"
    >
      <div class="modal-dialog modal-lg modal-dialog-scrollable">
        <div class="modal-content">
          <div class="modal-header">
            <h1 class="modal-title fs-5" id="pasteBlueprintModalLabel"><i
                class="fa-solid fa-paste"
              ></i>
              Paste a blueprint</h1>
            <button
              type="button"
              class="btn-close"
              data-bs-dismiss="modal"
              aria-label="Close"
            ></button>
          </div>
          <div class="modal-body">
            <Input
              @type="text"
              @value={{this.title}}
              class="form-control mb-3"
              placeholder="Blueprint title"
            />
            <Textarea
              @value={{this.json}}
              class="form-control font-monospace small"
              rows="14"
              placeholder="Paste blueprint JSON (types.json format)"
            />
            <div class="form-text mt-2">
              To create a blueprint with AI, give your AI assistant this guide
              and describe your project:
              <a
                href={{this.guideUrl}}
                target="_blank"
                rel="noopener noreferrer"
                class="text-break"
              >{{this.guideUrl}}</a>
              <button
                type="button"
                class="btn btn-sm btn-link p-0 ms-1 align-baseline"
                title="Copy link"
                {{on "click" this.copyGuideUrl}}
              ><i class="fa-regular fa-copy"></i></button>
            </div>
            <div class="form-text">
              The blueprint is saved as inactive. Use it from the blueprints
              menu.
            </div>
            {{#if this.error}}
              <div class="alert alert-warning mt-3 mb-0" role="alert">
                <i class="fa-solid fa-triangle-exclamation"></i>
                {{this.error}}
              </div>
            {{/if}}
          </div>
          <div
            class="modal-footer p-1 d-flex align-items-center justify-content-end"
          >
            <button
              type="button"
              class="btn btn-primary"
              disabled={{this.saving}}
              {{on "click" this.save}}
            >Save blueprint</button>
          </div>
        </div>
      </div>
    </div>
  </template>
}
