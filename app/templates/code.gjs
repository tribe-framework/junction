import pageTitle from 'ember-page-title/helpers/page-title';
import Header from '../components/header.gjs';
import Editor from '../components/code/editor.gjs';
<template>
  {{pageTitle "Code"}}

  <Header />

  <div class="px-2">
    {{#each @model key="@identity" as |workspace|}}
      <Editor @workspace={{workspace}} />
    {{/each}}
  </div>
  {{outlet}}
</template>
