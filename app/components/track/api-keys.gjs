import Component from '@glimmer/component';
import ENV from 'junction/config/environment';
import junctionName from '../../utils/junction-name.js';
import CodeSamples from '../ui/code-samples.gjs';
import CopyButton from '../ui/copy-button.gjs';

export default class ApiKeysComponent extends Component {
  apiUrl = ENV.TribeENV.API_URL;

  get javascriptSnippet() {
    return `// Using fetch to access your ${junctionName} API
const response = await fetch('${this.apiUrl}/api.php/webapp/0', {
  method: 'GET',
  headers: {
    'Content-Type': 'application/vnd.api+json',
    'Authorization': 'Bearer YOUR_API_KEY_HERE'
  }
});
const data = await response.json();
console.log(data);`;
  }

  get curlSnippet() {
    return `curl -X GET \\
  '${this.apiUrl}/api.php/webapp/0' \\
  -H 'Content-Type: application/vnd.api+json' \\
  -H 'Authorization: Bearer YOUR_API_KEY_HERE'`;
  }

  get samples() {
    return [
      { title: 'JavaScript', code: this.javascriptSnippet },
      { title: 'cURL', code: this.curlSnippet },
    ];
  }

  <template>
    <div class="inline">
      <span class="mono">{{this.apiUrl}}</span>
      <CopyButton @text={{this.apiUrl}} @label="Copy API URL" />
    </div>
    <CodeSamples @samples={{this.samples}} />
  </template>
}
