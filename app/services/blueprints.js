import Service from '@ember/service';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { later } from '@ember/runloop';
import { service } from '@ember/service';
import { Modal } from 'bootstrap';

export const BLUEPRINT_GUIDE_URL =
  'https://raw.githubusercontent.com/tribe-framework/types.json/refs/heads/master/README.md';

export const JUNCTION_TYPES = [
  'file_record',
  'blueprint_record',
  'deleted_record',
  'apikey_record',
  'platform_record',
];

export default class BlueprintsService extends Service {
  @service colormodes;
  @service types;
  @service store;
  @service type;
  @service auth;

  @tracked myBlueprints = [];

  @action
  async downloadCurrentBlueprint() {
    this.type.loadingSearchResults = true;

    let j = this.types.json.modules;

    var types_json = [];
    Object.entries(j).forEach((v) => {
      let type_slug = v[0];
      let type_obj = v[1];

      if (
        type_slug != 'deleted_record' &&
        type_slug != 'platform_record' &&
        type_slug != 'blueprint_record' &&
        type_slug != 'file_record' &&
        type_slug != 'apikey_record'
      ) {
        types_json[type_slug] = type_obj;
      }
    });

    later(
      this,
      () => {
        const jsonString = JSON.stringify(
          Object.fromEntries(Object.entries(types_json)),
          null,
          2,
        );

        const blob = new Blob([jsonString], { type: 'application/json' });
        let t = Math.floor(new Date().getTime() / 1000);

        const link = document.createElement('a');
        link.href = URL.createObjectURL(blob);
        link.download = 'Blueprint-' + t + '.types.json';

        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);

        this.type.loadingSearchResults = false;
      },
      1000,
    );
  }

  @action
  async downloadCurrentSimplifiedBlueprint() {
    this.type.loadingSearchResults = true;

    let types_json = this.types.simplifiedJson;

    later(
      this,
      () => {
        const jsonString = JSON.stringify(
          Object.fromEntries(Object.entries(types_json)),
          null,
          2,
        );

        const blob = new Blob([jsonString], { type: 'application/json' });
        let t = Math.floor(new Date().getTime() / 1000);

        const link = document.createElement('a');
        link.href = URL.createObjectURL(blob);
        link.download = 'Blueprint-' + t + '.simplified-types.json';

        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);

        this.type.loadingSearchResults = false;
      },
      1000,
    );
  }

  parseBlueprint(input) {
    let parsed = input;

    if (typeof input === 'string') {
      const text = input
        .trim()
        .replace(/^```(?:json)?\s*/i, '')
        .replace(/\s*```$/, '');
      parsed = JSON.parse(text);
    }

    if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
      throw new Error('The blueprint must be a JSON object.');
    }

    const types = {};
    Object.entries(parsed).forEach(([slug, definition]) => {
      if (JUNCTION_TYPES.includes(slug)) return;

      if (slug === 'webapp') {
        const { total_objects, size_in_gb, ...webapp } = definition ?? {};
        types.webapp = webapp;
        return;
      }

      if (
        !definition ||
        typeof definition !== 'object' ||
        !Array.isArray(definition.modules)
      ) {
        throw new Error(`Track "${slug}" has no modules array.`);
      }

      const { total_objects, ...track } = definition;
      types[slug] = track;
    });

    if (!Object.keys(types).some((slug) => slug !== 'webapp')) {
      throw new Error('The blueprint has no tracks.');
    }

    return types;
  }

  @action
  async saveExternalBlueprint(title, input) {
    const types = this.parseBlueprint(input);

    const record = this.store.createRecord('blueprint_record', {
      modules: {
        title: title || types.webapp?.name || 'Pasted blueprint',
        active: false,
        blueprint: JSON.stringify(types, null, 2),
        content_privacy: 'private',
      },
    });

    await record.save();
    await this.getBlueprints();
  }

  @action
  async changeBlueprint(blueprint) {
    if (!blueprint || blueprint.modules === undefined) return;

    let types;
    try {
      types = this.parseBlueprint(blueprint.modules.blueprint);
    } catch (error) {
      alert(error.message);
      return;
    }

    this.type.loadingSearchResults = true;

    const { total_objects, size_in_gb, ...webapp } =
      this.types.json.modules.webapp ?? {};
    types.webapp = webapp;

    blueprint.modules = {
      ...blueprint.modules,
      active: true,
      blueprint: JSON.stringify(types, null, 2),
    };

    await blueprint.save();
    window.location.href = '/';
  }

  @action
  async clearBlueprint() {
    var userResponse = confirm(
      'Are you sure you want to clear the blueprint? This will remove all your tracks. This does not affect the data saved. You can undo this step.',
    );

    if (userResponse) {
      this.type.loadingSearchResults = true;

      var types_json = [];
      Object.entries(this.types.json.modules).forEach((v) => {
        if (v[0] === 'webapp') types_json['webapp'] = v[1];
      });

      types_json['webapp']['project_description'] = '';

      this.types.json.modules = { ...Object.assign({}, types_json) };
      await this.types.json.save();
      window.location.href = '/';
    }
  }

  @action
  async getBlueprints() {
    this.myBlueprints = await this.store.query('blueprint_record', {
      show_public_objects_only: false,
    });
  }
}
