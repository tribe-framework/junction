import Service, { service } from '@ember/service';
import ENV from 'junction/config/environment';

export default class UploadsService extends Service {
  @service store;

  async save(file) {
    let data;
    try {
      const response = await file.upload(`${ENV.TribeENV.API_URL}/uploads.php`);
      data = await response.json();
    } catch {
      file.state = 'aborted';
      return null;
    }
    if (data.status !== 'success') {
      alert(data.error_message ?? 'The upload failed.');
      return null;
    }
    await this.store
      .createRecord('file_record', {
        modules: {
          title: data.file.name,
          mime: data.file.mime,
          url: data.file.url,
          file: data.file,
          content_privacy: 'private',
        },
      })
      .save()
      .catch(() => {});
    return data.file;
  }
}
