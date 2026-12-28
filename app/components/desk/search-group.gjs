import { fn } from '@ember/helper';
import { on } from '@ember/modifier';

<template>
  <section aria-label={{@title}}>
    <h3 class="label">{{@title}}
      <span class="count">{{@group.found}}</span></h3>
    {{#if @group.hits.length}}
      {{yield @group.hits}}
      {{#if @group.hasMore}}
        <button
          type="button"
          class="text-button link"
          disabled={{@group.isLoading}}
          {{on "click" (fn @onMore @name)}}
        >{{if @group.isLoading "Loading" "Show more"}}</button>
      {{/if}}
    {{else}}
      <p class="muted">No matches</p>
    {{/if}}
  </section>
</template>
