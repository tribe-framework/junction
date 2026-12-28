import { on } from '@ember/modifier';
import fileUrl from '../../helpers/file-url.js';
import CopyButton from '../ui/copy-button.gjs';

const urlOf = (file) => (typeof file === 'string' ? file : file.url);

const streamOf = (file) => file.cloudflare_stream?.result;

const linkOf = (file) => streamOf(file)?.playback?.hls ?? fileUrl(urlOf(file));

const thumbnailOf = (file) =>
  streamOf(file)?.thumbnail ?? (file.xs?.url ? fileUrl(file.xs.url) : null);

const nameOf = (file) => {
  const url = String(urlOf(file) ?? '');
  return url.split('/uploads/')[1] ?? url;
};

<template>
  <div class="row">
    {{#if (thumbnailOf @file)}}
      <img src={{thumbnailOf @file}} height="32" alt="" />
    {{/if}}
    <a
      class="row-title"
      href={{fileUrl (urlOf @file)}}
      target="_blank"
      rel="noopener noreferrer"
    >{{nameOf @file}}</a>
    <CopyButton @text={{linkOf @file}} @label="Copy link" />
    <button
      type="button"
      class="text-button danger"
      {{on "click" @onRemove}}
    >Remove</button>
  </div>
</template>
