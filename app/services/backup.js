import LoomService from './loom.js';
import ENV from 'junction/config/environment';

export default class BackupService extends LoomService {
  get endpoint() {
    return (ENV.TribeENV?.API_URL ?? '').replace(/\/+$/, '') + '/backup.php';
  }

  async ask(body) {
    this.errorMessage = null;
    try {
      const data = await this.request(body);
      if (data.status === 'success') return data;
      this.errorMessage = data.error_message ?? 'The request failed.';
    } catch {
      this.errorMessage = 'Could not reach the server.';
    }
    return null;
  }
}
