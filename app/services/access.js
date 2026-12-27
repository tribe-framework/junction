import LoomService from './loom.js';
import ENV from 'junction/config/environment';

export default class AccessService extends LoomService {
  get endpoint() {
    return (ENV.TribeENV?.API_URL ?? '').replace(/\/+$/, '') + '/access.php';
  }
}
