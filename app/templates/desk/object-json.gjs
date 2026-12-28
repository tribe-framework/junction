import pageTitle from 'ember-page-title/helpers/page-title';
import ObjectJson from '../../components/object/json.gjs';
<template>
  {{pageTitle "JSON"}}
  {{#each @model key="@identity" as |target|}}
    <ObjectJson @type={{target.type}} @record={{target.record}} />
  {{/each}}
</template>
