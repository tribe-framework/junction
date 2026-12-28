import pageTitle from 'ember-page-title/helpers/page-title';
import FieldEditor from '../../../components/track/field-editor.gjs';
<template>
  {{pageTitle "Field"}}
  {{#each @model key="@identity" as |slug|}}
    <FieldEditor @slug={{slug}} />
  {{/each}}
</template>
