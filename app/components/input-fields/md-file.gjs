import SingleFile from './single-file.gjs';

const extensions = ['md', 'markdown'];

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
