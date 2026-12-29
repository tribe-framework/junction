import Service from '@ember/service';
import { tracked } from '@glimmer/tracking';
import ENV from 'junction/config/environment';

export default class CodeService extends Service {
  @tracked hasUnsaved = false;
  target = null;
  origin = null;

  get apiUrl() {
    return (ENV.TribeENV?.API_URL ?? '').replace(/\/+$/, '');
  }

  async request(url, body) {
    const options = { headers: { Accept: 'application/json' } };
    if (body) {
      options.method = 'POST';
      options.headers['Content-Type'] = 'application/json';
      options.body = JSON.stringify(body);
    }
    let response;
    try {
      response = await fetch(`${this.apiUrl}/${url}`, options);
    } catch {
      return { status: 'error', error_message: 'Could not reach the server.' };
    }
    try {
      return await response.json();
    } catch {
      return {
        status: 'error',
        error_message: `The server sent an invalid response (${response.status}).`,
      };
    }
  }
}
