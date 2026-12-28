import pageTitle from 'ember-page-title/helpers/page-title';
import ObjectEditor from '../../components/object/editor.gjs';
<template>
  {{pageTitle "Object"}}
  {{#each @model key="@identity" as |target|}}
    <ObjectEditor @type={{target.type}} @record={{target.record}} />
  {{/each}}
</template>
