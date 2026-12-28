import pageTitle from 'ember-page-title/helpers/page-title';
import ObjectEditor from '../../../components/object/editor.gjs';
<template>
  {{pageTitle "Selected objects"}}
  <ObjectEditor @type={{@model}} @isBulk={{true}} />
</template>
