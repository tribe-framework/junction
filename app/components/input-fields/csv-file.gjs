import SingleFile from './single-file.gjs';

const extensions = ['csv'];

<template>
  <SingleFile
    @field={{@field}}
    @type={{@type}}
    @id={{@id}}
    @inputId={{@inputId}}
    @values={{@values}}
    @onChange={{@onChange}}
    @extensions={{extensions}}
  />
</template>
