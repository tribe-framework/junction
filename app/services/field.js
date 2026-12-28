import Service, { service } from '@ember/service';
import { action } from '@ember/object';
import { tracked } from '@glimmer/tracking';

export const toSlug = (text) =>
  text
    .toLowerCase()
    .replace(/ /g, '_')
    .replace(/[^\w-]+/g, '')
    .replace(/-/g, '_');

const FLAGS = {
  isMultiple: 'input_multiple',
  isRequired: 'input_required',
  isUnique: 'input_unique',
  isListed: 'list_field',
  isSearchable: 'list_searchable',
  isSortable: 'list_sortable',
};

export default class FieldService extends Service {
  @service tray;
  @service types;

  linkedInputTypes = [
    {
      title: 'Select (for slug based auto-linking)',
      slug: 'select',
      var: 'string',
      multi: false,
    },
    {
      title: 'Number (for ID based manual entry)',
      slug: 'number',
      var: 'int',
      multi: false,
    },
    {
      title: 'Text (for comma-separated IDs manual entry)',
      slug: 'text',
      var: 'string',
      multi: false,
    },
  ];

  inputTypes = [
    { title: 'Text', slug: 'text', var: 'string', multi: false },
    { title: 'Textarea', slug: 'textarea', var: 'string', multi: false },
    { title: 'Rich text editor', slug: 'editorjs', var: 'json', multi: false },
    { title: 'Select', slug: 'select', var: 'string', multi: false },
    { title: 'URL', slug: 'url', var: 'string', multi: false },
    { title: 'Password', slug: 'password', var: 'string', multi: false },
    { title: 'Hidden', slug: 'hidden', var: 'string', multi: false },
    { title: 'Email address', slug: 'email', var: 'string', multi: false },
    { title: 'Phone number', slug: 'tel', var: 'string', multi: false },
    { title: 'Number', slug: 'number', var: 'int', multi: false },
    {
      title: 'Date and time',
      slug: 'datetime-local',
      var: 'string',
      multi: false,
    },
    { title: 'Date only', slug: 'date', var: 'string', multi: false },
    { title: 'Time only', slug: 'time', var: 'string', multi: false },
    {
      title: 'File uploader',
      slug: 'file_uploader',
      var: 'json',
      multi: false,
    },
    { title: 'Single file', slug: 'single-file', var: 'json', multi: false },
    { title: 'CSV file', slug: 'csv-file', var: 'json', multi: false },
    { title: 'HTML file', slug: 'html-file', var: 'json', multi: false },
    { title: 'Markdown file', slug: 'md-file', var: 'json', multi: false },
    { title: 'Color', slug: 'color', var: 'string', multi: false },
    { title: 'Checkbox', slug: 'checkbox', var: 'bool', multi: false },
  ];

  @tracked track = null;
  @tracked current = null;
  @tracked placeholder = '';
  @tracked inputType = null;
  @tracked isLinked = false;
  @tracked linkedType = '';
  @tracked options = [];
  @tracked isMultiple = false;
  @tracked isRequired = false;
  @tracked isUnique = false;
  @tracked isListed = false;
  @tracked isSearchable = false;
  @tracked isSortable = false;

  get isPrimary() {
    return this.current?.input_primary === true;
  }

  get availableInputTypes() {
    return this.isLinked ? this.linkedInputTypes : this.inputTypes;
  }

  get linkableTypes() {
    return Object.values(this.types.json.modules)
      .map((type) => type.slug)
      .filter((slug) => slug && slug !== 'webapp' && !slug.includes('_record'));
  }

  get fields() {
    return this.types.json.modules[this.track]?.modules ?? [];
  }

  @action
  open(track, slug) {
    this.track = track;
    this.current = this.fields.find((field) => field.input_slug === slug);
    if (!this.current) return;
    const { current } = this;
    this.placeholder = current.input_placeholder ?? '';
    this.linkedType = current.linked_type || '';
    this.isLinked = Boolean(current.linked_type);
    this.inputType =
      this.inputTypes.find((type) => type.slug === current.input_type) ?? null;
    this.options = Array.isArray(current.input_options)
      ? current.input_options.map((option) => ({ ...option }))
      : [];
    Object.entries(FLAGS).forEach(([key, name]) => {
      this[key] = current[name] === true;
    });
  }

  @action
  set(key, value) {
    this[key] = value;
    this.tray.markUnsaved();
  }

  @action
  setLinked(isLinked) {
    this.set('isLinked', isLinked);
    if (isLinked) this.inputType = this.linkedInputTypes[0];
  }

  @action
  addOption() {
    this.set('options', [...this.options, { title: '', slug: '' }]);
  }

  @action
  changeOption(index, key, event) {
    this.options[index][key] = event.target.value;
  }

  @action
  removeOption(index) {
    this.set(
      'options',
      this.options.filter((_, other) => other !== index),
    );
  }

  get savedOptions() {
    const { input_options: options } = this.current;
    if (options && !Array.isArray(options)) return options;
    return this.options
      .map(({ title, slug, ...rest }) => ({
        ...rest,
        title: title || slug,
        slug: slug || toSlug(title),
      }))
      .filter((option) => option.slug);
  }

  async write(fields) {
    await this.types.update(this.track, { modules: fields });
  }

  async create(name) {
    const slug = toSlug(name);
    if (this.fields.some((field) => field.input_slug === slug)) {
      alert('A field with this name already exists.');
      return null;
    }
    await this.write([
      ...this.fields,
      {
        input_slug: slug,
        input_type: 'text',
        input_placeholder: name,
        list_field: false,
        list_searchable: false,
        list_sortable: false,
        var_type: 'string',
      },
    ]);
    return slug;
  }

  async save() {
    const { current } = this;
    if (!this.inputType) {
      alert('Choose an input type.');
      return false;
    }
    const saved = {
      ...current,
      input_primary: this.isPrimary,
      input_unique: this.isPrimary && this.isUnique,
      input_type: this.inputType.slug,
      input_multiple: this.isMultiple,
      input_options: this.savedOptions,
      input_required: this.isRequired,
      input_placeholder: this.placeholder || `Enter ${current.input_slug}`,
      linked_type: this.isLinked ? this.linkedType : '',
      list_field: this.isListed,
      list_searchable: this.isSearchable,
      list_sortable: this.isSortable,
      var_type: this.inputType.var,
    };
    await this.write(
      this.fields.map((field) =>
        field.input_slug === current.input_slug ? saved : field,
      ),
    );
    return true;
  }

  remove() {
    return this.write(
      this.fields.filter(
        (field) => field.input_slug !== this.current.input_slug,
      ),
    );
  }

  reorder(slugs) {
    return this.write(
      slugs.map((slug) =>
        this.fields.find((field) => field.input_slug === slug),
      ),
    );
  }
}
