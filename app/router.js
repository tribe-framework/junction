import EmberRouter from '@embroider/router';
import config from 'junction/config/environment';
import { addRoutes } from './utils/plugins.js';

export default class Router extends EmberRouter {
  location = config.locationType;
  rootURL = config.rootURL;
}

Router.map(function () {
  this.route('auth');
  this.route('public', { path: '/public/form/:slug' });
  this.route('code', { path: '/code/:workspace' });

  this.route('desk', { path: '/' }, function () {
    this.route('analytics');

    this.route('blueprint');
    this.route('new-track', { path: '/blueprint/new' });
    this.route('paste-blueprint', { path: '/blueprint/paste' });

    this.route('applications');
    this.route('serve');
    this.route('deploy');
    this.route('git');
    this.route('claude');
    this.route('chatgpt');
    this.route('addresses');
    this.route('threads');
    this.route('backup');
    this.route('versions');
    this.route('plugins');
    this.route('settings');

    this.route('track', { path: '/track/:slug' }, function () {
      this.route('selection');
      this.route('fields');
      this.route('new-field');
      this.route('field', { path: '/field/:field' });
      this.route('form');
      this.route('csv');
      this.route('duplicates');
      this.route('api');
      this.route('settings');
    });

    this.route('new-object', { path: '/object/new' });
    this.route('object', { path: '/object/:type/:id' });
    this.route('object-json', { path: '/object/:type/:id/json' });

    this.route('search');
    this.route('dist');
    this.route('access');

    addRoutes(this, 'deskRoutes');
  });

  addRoutes(this, 'routes');
});
