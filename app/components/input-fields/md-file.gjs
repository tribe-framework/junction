import SingleFile from './single-file.gjs';

const extensions = ['md', 'markdown'];

<template>
  <SingleFile
    @mutObjectModuleValue={{@mutObjectModuleValue}}
    @type={{@type}}
    @module={{@module}}
    @id={{@id}}
    @object={{@object}}
    @extensions={{extensions}}
    @icon="fa-file-lines"
    @label="Markdown file"
  />
</template>
