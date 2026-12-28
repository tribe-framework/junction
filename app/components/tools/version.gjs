import { on } from '@ember/modifier';

<template>
  <section class="block">
    <h2 class="section-title">{{@title}}
      {{#if @source}}<span class="muted">from {{@source}}</span>{{/if}}</h2>
    <dl class="facts">
      <dt>Installed</dt>
      <dd>{{if @package.installed @package.installed "Unknown"}}</dd>
      <dt>{{if @latestLabel @latestLabel "Latest tag"}}</dt>
      <dd>
        {{#if @package.latest}}
          {{#if @package.latest.html_url}}
            <a
              href={{@package.latest.html_url}}
              target="_blank"
              rel="noopener noreferrer"
            >{{@package.latest.tag}}</a>
          {{else}}
            {{@package.latest.tag}}
          {{/if}}
          {{if @isUpToDate "(up to date)"}}
        {{else}}
          <span class="danger">{{@package.latest_error}}</span>
        {{/if}}
      </dd>
      {{#if @previous}}
        <dt>Previous</dt>
        <dd>{{@previous.label}},
          {{@previous.date}}
          <button
            type="button"
            class="text-button link"
            disabled={{@isBusy}}
            {{on "click" @onRevert}}
          >Revert</button></dd>
      {{/if}}
    </dl>
    {{yield}}
  </section>
</template>
