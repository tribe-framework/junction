import Service, { service } from '@ember/service';
import ENV from 'junction/config/environment';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';
import Model, { attr } from '@warp-drive/legacy/model';
import { getOwner } from '@ember/owner';

export const SYSTEM_TYPES = [
  'file_record',
  'blueprint_record',
  'deleted_record',
  'apikey_record',
  'platform_record',
];

export default class TypesService extends Service {
  @service store;

  @tracked json = this.store.peekRecord('webapp', '0', {
    include: ['total_objects'],
  });

  get webapp() {
    return this.json?.modules?.webapp ?? {};
  }

  get tracks() {
    return Object.values(this.json?.modules ?? {}).filter(
      (type) => type.slug && type.slug !== 'webapp' && type.hidden !== true,
    );
  }

  get hasTracks() {
    return Object.keys(this.json?.modules ?? {}).some(
      (slug) => slug !== 'webapp' && !SYSTEM_TYPES.includes(slug),
    );
  }

  get writableTracks() {
    return this.tracks.filter((track) => !track.readonly);
  }

  get simplifiedJson() {
    return this.simplify(this.json);
  }

  pluralOf = (track) =>
    track.slug === 'deleted_record' ? 'Trash' : track.plural;

  primaryOf(slug) {
    return (
      this.json?.modules?.[slug]?.modules?.find((field) => field.input_primary)
        ?.input_slug ?? 'title'
    );
  }

  linkedTypeOf = (field) => {
    const types = this.json.modules;
    const isSelect = ['select', 'key-value-pair'].includes(field.input_type);
    if (isSelect && types[field.input_slug]?.modules) return field.input_slug;
    return types[field.linked_type]?.modules ? field.linked_type : null;
  };

  async save(modules) {
    this.json.modules = modules;
    await this.json.save();
    await this.fetchAgain();
  }

  update(slug, changes) {
    const { modules } = this.json;
    return this.save({ ...modules, [slug]: { ...modules[slug], ...changes } });
  }

  remove(slug) {
    const modules = { ...this.json.modules };
    delete modules[slug];
    return this.save(modules);
  }

  reorder(slugs) {
    const { modules } = this.json;
    const queue = [...slugs];
    return this.save(
      Object.fromEntries(
        Object.keys(modules).map((slug) => {
          const next = slugs.includes(slug) ? queue.shift() : slug;
          return [next, modules[next]];
        }),
      ),
    );
  }

  registerModels() {
    const owner = getOwner(this);
    Object.keys(this.json.modules).forEach((slug) => {
      const name = `model:${slug.replace(/_/g, '-')}`;
      if (owner.hasRegistration(name)) return;
      owner.register(
        name,
        class DynamicModel extends Model {
          @attr slug;
          @attr modules;
        },
      );
    });
  }

  @action
  async fetchAgain() {
    if (!ENV.TribeENV.API_URL) return;
    this.json = await this.store.findRecord('webapp', '0', {
      include: ['total_objects'],
      reload: true,
    });
    this.registerModels();
  }

  simplify = (typesJson) => {
    const simplifiedTypes = {
      project_description: typesJson.modules.webapp.project_description ?? '',
      types: {},
    };

    // Iterate through each content type in the original file
    for (const [typeSlug, typeData] of Object.entries(typesJson.modules)) {
      if (
        typeSlug === 'webapp' ||
        SYSTEM_TYPES.includes(typeSlug) ||
        !typeData.modules ||
        !Array.isArray(typeData.modules)
      ) {
        continue;
      }

      // Create a new object for this type
      simplifiedTypes.types[typeSlug] = {};

      // Process each module in the content type
      typeData.modules.forEach((module) => {
        const slug = module.input_slug;
        let varType =
          (module.var_type ?? 'string') +
          (module.linked_type ? ' | *' + module.linked_type : '');

        // Handle select options if they exist
        if (
          module.input_options &&
          Array.isArray(module.input_options) &&
          module.input_options.length > 0
        ) {
          const optionSlugs = module.input_options.map((option) => option.slug);

          // Add the piped extension to the var_type
          if (optionSlugs.length > 0) {
            varType += ` | ${optionSlugs.join(', ')}`;
          }
        }

        // Add the module to the simplified type
        simplifiedTypes.types[typeSlug][slug] = varType;
      });
    }

    return simplifiedTypes;
  };
}
