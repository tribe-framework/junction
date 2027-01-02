import LoomService from './loom.js';
import ENV from 'junction/config/environment';

export default class ThreadsService extends LoomService {
  get endpoint() {
    return (ENV.TribeENV?.API_URL ?? '').replace(/\/+$/, '') + '/loom.php';
  }

  get threads() {
    return this.status?.threads ?? [];
  }
}
