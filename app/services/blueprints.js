import Service, { service } from '@ember/service';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { SYSTEM_TYPES } from './types.js';

export const BLUEPRINT_GUIDE_URL =
  'https://raw.githubusercontent.com/tribe-framework/types.json/refs/heads/master/README.md';

function downloadJson(data, name) {
  const link = document.createElement('a');
  link.href = URL.createObjectURL(
    new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' }),
  );
  link.download = name;
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 60000);
}

const stamp = () => Math.floor(Date.now() / 1000);

export default class BlueprintsService extends Service {
  @service types;
  @service store;

  @tracked myBlueprints = [];
  @tracked isWorking = false;

  @action
  downloadCurrent() {
    downloadJson(
      Object.fromEntries(
        Object.entries(this.types.json.modules).filter(
          ([slug]) => !SYSTEM_TYPES.includes(slug),
        ),
      ),
      `Blueprint-${stamp()}.types.json`,
    );
  }

  @action
  downloadSimplified() {
    downloadJson(
      this.types.simplifiedJson,
      `Blueprint-${stamp()}.simplified-types.json`,
    );
  }

  @action
  download(record) {
    try {
      downloadJson(
        this.parseBlueprint(record.modules.blueprint),
        `${record.modules.slug ?? 'Blueprint'}.types.json`,
      );
    } catch (error) {
      alert(error.message);
    }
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
      if (SYSTEM_TYPES.includes(slug)) return;

      if (slug === 'webapp') {
        types.webapp = { ...definition };
        delete types.webapp.total_objects;
        delete types.webapp.size_in_gb;
        return;
      }

      if (
        !definition ||
        typeof definition !== 'object' ||
        !Array.isArray(definition.modules)
      ) {
        throw new Error(`Track "${slug}" has no modules array.`);
      }

      types[slug] = { ...definition };
      delete types[slug].total_objects;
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

    if (
      !confirm(
        `Use ${blueprint.modules.title}? Its tracks replace the current tracks. Saved objects are not deleted.`,
      )
    )
      return;

    this.isWorking = true;
    const webapp = { ...this.types.webapp };
    delete webapp.total_objects;
    delete webapp.size_in_gb;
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
    if (
      !confirm(
        'Reset the blueprint? This removes all your tracks. Saved objects are not deleted. You can undo this step.',
      )
    )
      return;
    this.isWorking = true;
    await this.types.save({
      webapp: { ...this.types.webapp, project_description: '' },
    });
    window.location.href = '/';
  }

  @action
  async getBlueprints() {
    this.myBlueprints = await this.store.query('blueprint_record', {
      show_public_objects_only: false,
    });
  }
}
