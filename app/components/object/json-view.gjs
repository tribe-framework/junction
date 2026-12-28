import { htmlSafe } from '@ember/template';
import { prettyPrintJson } from 'pretty-print-json';

const prettify = (modules) =>
  htmlSafe(
    prettyPrintJson.toHtml(
      { type: modules.type, id: modules.id, slug: modules.slug, modules },
      { quoteKeys: true, trailingCommas: false },
    ),
  );

<template>
  <pre class="output json-container">{{prettify @modules}}</pre>
</template>
