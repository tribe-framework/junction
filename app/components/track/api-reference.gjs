import Component from '@glimmer/component';
import { service } from '@ember/service';
import CodeSamples from '../ui/code-samples.gjs';

export default class ApiReferenceComponent extends Component {
  @service track;

  get javascriptSnippet() {
    return `// Example of fetching data from your Junction API
const fetchJunctionData = async () => {
  const response = await fetch('${this.track.apiUrl}', {
    method: 'GET',
    headers: {
      'Content-Type': 'application/vnd.api+json'
    }
  });
  
  if (!response.ok) {
    throw new Error('Network response was not ok');
  }
  
  return await response.json();
};

// Example of creating data in your Junction API
const createJunctionData = async (data) => {
  const response = await fetch('${this.track.apiUrl}', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/vnd.api+json',
      'Authorization': 'Bearer YOUR_API_KEY_HERE'
    },
    body: JSON.stringify({
      data: {
        type: '${this.track.slug}',
        attributes: {
          modules: {
            title: data.title,
            content_privacy: data.privacy || 'public',
            // Add other attributes as needed
            type: '${this.track.slug}'
          }
        }
      }
    })
  });
  
  if (!response.ok) {
    throw new Error('Failed to create data');
  }
  
  return await response.json();
};

// GET usage example
try {
  const data = await fetchJunctionData();
  console.log('Junction data:', data);
} catch (error) {
  console.error('Error fetching junction data:', error);
}

// POST usage example
try {
  const newData = await createJunctionData({
    title: 'New ${this.track.current.name}',
    privacy: 'public'
  });
  console.log('Created new data:', newData);
} catch (error) {
  console.error('Error creating data:', error);
}`;
  }

  get curlSnippet() {
    return `# Basic GET request to fetch ${this.track.current.name} data
curl -X GET \\
  '${this.track.apiUrl}' \\
  -H 'Content-Type: application/vnd.api+json'

# POST request to create ${this.track.current.name} with authorization
curl -X POST \\
  '${this.track.apiUrl}' \\
  -H 'Content-Type: application/vnd.api+json' \\
  -H 'Authorization: Bearer YOUR_API_KEY_HERE' \\
  -d '{
    "data": {
      "type": "${this.track.slug}",
      "attributes": {
        "modules": {
          "title": "New ${this.track.current.name}",
          "content_privacy": "public",
          "type": "${this.track.slug}"
        }
      }
    }
  }'`;
  }

  get samples() {
    return [
      { title: 'JavaScript', code: this.javascriptSnippet },
      { title: 'cURL', code: this.curlSnippet },
    ];
  }

  <template><CodeSamples @samples={{this.samples}} /></template>
}
