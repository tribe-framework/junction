import Route from '@ember/routing/route';
import { service } from '@ember/service';

const OPEN_ROUTES = ['auth', 'public'];

export default class ApplicationRoute extends Route {
  @service auth;
  @service blueprints;
  @service lights;
  @service router;
  @service store;
  @service types;

  async beforeModel(transition) {
    this.lights.apply(transition.to?.name === 'auth' || this.lights.isDim);
    const needsLogin = !OPEN_ROUTES.includes(transition.to?.name);
    const isLoggedIn = needsLogin && (await this.auth.checkIfLoggedIn());

    await this.types.fetchAgain();

    if (needsLogin && !isLoggedIn) {
      const { pathname, search } = window.location;
      this.auth.returnPath = pathname + search;
      this.router.transitionTo('auth');
    } else if (isLoggedIn) {
      await this.blueprints.getBlueprints();
    }
  }

  model() {
    return this.store.findRecord('webapp', '0', {
      include: ['total_objects'],
      backgroundReload: false,
    });
  }

  afterModel(webapp) {
    const linked = Object.values(webapp.modules)
      .flatMap((type) => type.modules ?? [])
      .filter(
        (field) =>
          ['select', 'key-value-pair'].includes(field.input_type) &&
          field.input_slug !== 'content_privacy',
      )
      .map((field) => this.types.linkedTypeOf(field))
      .filter(Boolean);

    new Set(linked).forEach((slug) =>
      this.store
        .query(slug, {
          show_public_objects_only: false,
          page: { limit: -1 },
        })
        .catch(() => {}),
    );

    document.querySelector('#loadingHTML')?.classList.add('d-none');
  }
}
