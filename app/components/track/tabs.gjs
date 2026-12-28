import Component from '@glimmer/component';
import { service } from '@ember/service';
import { LinkTo } from '@ember/routing';

const TABS = [
  { title: 'Table', route: 'desk.track.index' },
  { title: 'Fields', route: 'desk.track.fields', except: ['deleted', 'file'] },
  {
    title: 'Public form',
    route: 'desk.track.form',
    except: ['deleted', 'apikey', 'platform'],
  },
  {
    title: 'CSV',
    route: 'desk.track.csv',
    except: ['deleted', 'apikey', 'platform'],
  },
  {
    title: 'Duplicates',
    route: 'desk.track.duplicates',
    except: ['deleted', 'apikey', 'platform'],
  },
  {
    title: 'API',
    route: 'desk.track.api',
    except: ['deleted', 'file', 'platform'],
  },
  {
    title: 'Track settings',
    route: 'desk.track.settings',
    except: ['deleted', 'file'],
  },
];

export default class TrackTabsComponent extends Component {
  @service track;

  get tabs() {
    const system = this.track.slug?.match(/^(.+)_record$/)?.[1];
    return TABS.filter(({ except }) => !except?.includes(system));
  }

  <template>
    <nav class="choices" aria-label="Track">
      {{#each this.tabs key="route" as |tab|}}
        <LinkTo @route={{tab.route}} class="choice">{{tab.title}}</LinkTo>
      {{/each}}
    </nav>
  </template>
}
