import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import GitDiff from './git-diff.gjs';

const formatDate = (seconds) => new Date(seconds * 1000).toLocaleString();

<template>
  {{#each @commits key="sha" as |commit|}}
    <button
      type="button"
      class="row"
      {{on "click" (fn @onToggle "commit" commit.sha)}}
    >
      <span class="row-title"><span class="mono muted">{{commit.short}}</span>
        {{commit.subject}}</span>
      <span class="muted">{{commit.author}}, {{formatDate commit.time}}</span>
    </button>
    {{#if (@isOpen "commit" commit.sha)}}
      {{#if @diff}}<GitDiff @diff={{@diff}} />{{/if}}
    {{/if}}
  {{/each}}
</template>
