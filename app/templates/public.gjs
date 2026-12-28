import pageTitle from 'ember-page-title/helpers/page-title';
import { on } from '@ember/modifier';
import ENV from 'junction/config/environment';
import fileUrl from '../helpers/file-url.js';
import Wordmark from '../components/logo/wordmark.gjs';
import ObjectEditor from '../components/object/editor.gjs';

const junctionUrl = ENV.JUNCTION_URL || '/';

const buttonText = (track) =>
  track.public_form.button_text || `New ${track.name}`;

<template>
  {{pageTitle "Form"}}

  {{#if @model.public_form.is_live}}
    <div class="ui public">
      <header class="gutter header">
        <Wordmark @width="140" @color="var(--ink)" />
        <nav class="header-nav" aria-label="Display">
          <button
            type="button"
            class="text-button"
            aria-pressed="{{@controller.lights.isDim}}"
            {{on "click" @controller.lights.toggle}}
          >{{if @controller.lights.isDim "Lights on" "Dim"}}</button>
        </nav>
      </header>

      <main class="gutter public-main">
        {{#if @model.public_form.cover_url}}
          <img
            class="public-cover"
            src={{fileUrl @model.public_form.cover_url}}
            alt=""
          />
        {{/if}}

        {{#if @controller.isSent}}
          <p class="public-lead" role="status">{{if
              @model.public_form.thankyou_text
              @model.public_form.thankyou_text
              "Your response is saved."
            }}</p>
        {{else}}
          {{#if @model.public_form.title}}
            <h1 class="title">{{@model.public_form.title}}</h1>
          {{/if}}
          {{#if @model.public_form.description}}
            <p class="public-lead">{{@model.public_form.description}}</p>
          {{/if}}
          {{#unless @model.readonly}}
            {{#if @controller.isFilling}}
              <ObjectEditor
                @type={{@model.slug}}
                @record={{null}}
                @onSaved={{@controller.finish}}
              />
            {{else}}
              <button
                type="button"
                class="button"
                {{on "click" @controller.fill}}
              >{{buttonText @model}}</button>
            {{/if}}
          {{/unless}}
        {{/if}}
      </main>

      <footer class="gutter public-foot">
        <a
          class="muted"
          href={{junctionUrl}}
          target="_blank"
          rel="noopener noreferrer"
        >Powered by <Wordmark @width="92" @color="currentColor" /></a>
      </footer>
    </div>
  {{/if}}

  {{outlet}}
</template>
