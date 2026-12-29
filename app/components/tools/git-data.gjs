import { fn } from '@ember/helper';
import { on } from '@ember/modifier';
import GitDiff from './git-diff.gjs';

const plural = (count, word) => `${count} ${word}${count === 1 ? '' : 's'}`;

const formatDate = (seconds) => new Date(seconds * 1000).toLocaleString();

const isBackup = (branch) => branch.kind === 'backup';

const titleOf = (branch) =>
  isBackup(branch) ? `Backup before ${branch.query}` : branch.query;

const describe = (branch) =>
  [
    plural(branch.records, 'record'),
    plural(branch.files, 'file'),
    branch.exists
      ? branch.changes && plural(branch.changes, 'change')
      : 'no longer in the hosted git',
    branch.pushed_at
      ? `applied ${formatDate(branch.pushed_at)}`
      : formatDate(branch.created_at),
  ]
    .filter(Boolean)
    .join(', ');

const cloneCommand = (branch, url) =>
  `git clone --single-branch --branch ${branch.name} ${url}`;

<template>
  {{#each @branches key="name" as |branch|}}
    <button
      type="button"
      class="row"
      {{on "click" (fn @onToggle "data" branch.name)}}
    >
      <span class="row-title">{{titleOf branch}}</span>
      <span class="muted">{{describe branch}}</span>
    </button>
    {{#if (@isOpen "data" branch.name)}}
      {{#if branch.exists}}
        <pre class="output">{{cloneCommand branch @url}}</pre>
        {{#if branch.changes}}
          {{#if @diff}}<GitDiff @diff={{@diff}} />{{/if}}
        {{/if}}
      {{/if}}
      <div class="actions">
        {{#if (isBackup branch)}}
          {{#if branch.exists}}
            <button
              type="button"
              class="text-button"
              disabled={{@isWorking}}
              {{on "click" (fn @onRestore branch)}}
            >Restore</button>
          {{/if}}
        {{/if}}
        <button
          type="button"
          class="text-button danger"
          disabled={{@isWorking}}
          {{on "click" (fn @onDelete branch)}}
        >{{@deleteLabel}}</button>
      </div>
    {{/if}}
  {{/each}}
</template>
