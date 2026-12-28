import Service, { service } from '@ember/service';
import { tracked } from '@glimmer/tracking';

const copyOf = (value) => JSON.parse(JSON.stringify(value ?? {}));

export default class ObjectService extends Service {
  @service store;
  @service types;

  @tracked currentObject = null;
  @tracked viaPublicForm = false;
  listeners = new Set();

  onChange(listener) {
    this.listeners.add(listener);
    return () => this.listeners.delete(listener);
  }

  async changed() {
    await this.types.fetchAgain();
    this.listeners.forEach((listener) => listener());
  }

  titleOf = (record) => {
    const { modules = {} } = record ?? {};
    const primary = this.types.primaryOf(modules.type);
    const title = modules[primary] ?? modules.title ?? modules.slug;
    return title ? String(title) : `#${record?.id}`;
  };

  peek(type, key) {
    if (!this.types.json.modules[type]) return null;
    return (
      this.store
        .peekAll(type)
        .find(
          (record) =>
            record.id === String(key) || record.modules?.slug === String(key),
        ) ?? null
    );
  }

  async find(type, key) {
    const id = this.peek(type, key)?.id ?? String(key);
    return this.store.findRecord(type, id, { reload: true });
  }

  async callHook(type, event, id) {
    const url = this.types.json.modules[type]?.api_hooks?.[event];
    if (!url || id === undefined) return;
    fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ id }),
    });
  }

  async create(type, modules) {
    const record = this.store.createRecord(type, { modules });
    await record.save();
    this.callHook(type, 'on_create', record.id);
    await this.changed();
    return record;
  }

  async write(type, id, modules) {
    const record = await this.store.findRecord(type, id, {
      backgroundReload: false,
    });
    record.modules = modules;
    await record.save();
    this.callHook(type, 'on_update', id);
  }

  async update(type, id, modules) {
    await this.write(type, id, modules);
    await this.changed();
  }

  async updateMany(type, ids, modules) {
    await Promise.all(ids.map((id) => this.write(type, id, { ...modules })));
    await this.changed();
  }

  async remove(type, ids) {
    await Promise.all(
      ids.map(async (id) => {
        const record = await this.store.findRecord(type, id, {
          backgroundReload: false,
        });
        await record.destroyRecord();
        this.callHook(type, 'on_delete', id);
      }),
    );
    await this.changed();
  }

  async copy(record) {
    const modules = copyOf(record.modules);
    delete modules.id;
    delete modules.slug;
    return this.create(record.modules.type, modules);
  }

  async restore(record) {
    const modules = copyOf(record.modules);
    record.type = modules.deleted_type;
    record.modules = {
      ...modules,
      type: modules.deleted_type,
      deleted_type: '',
    };
    await record.save();
    await this.changed();
  }
}
