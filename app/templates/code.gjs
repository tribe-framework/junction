import pageTitle from 'ember-page-title/helpers/page-title';
import Header from '../components/desk/header.gjs';
import ToolLinks from '../components/desk/tool-links.gjs';
import Editor from '../components/code/editor.gjs';
<template>
  {{pageTitle "Code"}}

  <div class="ui">
    <Header><ToolLinks /></Header>
  </div>

  <div class="gutter">
    {{#each @model key="@identity" as |workspace|}}
      <Editor @workspace={{workspace}} />
    {{/each}}
  </div>
  {{outlet}}
</template>
