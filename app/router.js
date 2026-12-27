import EmberRouter from '@embroider/router';
import config from 'junction/config/environment';

export default class Router extends EmberRouter {
  location = config.locationType;
  rootURL = config.rootURL;
}

Router.map(function () {
  this.route('auth');
  this.route('type', { path: '/track/:slug' });
  this.route('search');
  this.route('public', { path: '/public/form/:slug' });
  this.route('docs');
  this.route('dist');
  this.route('threads');
  this.route('applications');
  this.route('code', { path: '/code/:workspace' });
  this.route('git');
  this.route('access');
});
