import pageTitle from 'ember-page-title/helpers/page-title';
import Editor from '../components/code/editor.gjs';
<template>
  {{pageTitle "Code"}}

  {{#each @model key="@identity" as |workspace|}}
    <Editor @workspace={{workspace}} />
  {{/each}}
  {{outlet}}
</template>
