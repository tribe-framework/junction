import SingleFile from './single-file.gjs';

const extensions = ['html', 'htm'];

<template>
  <SingleFile
    @mutObjectModuleValue={{@mutObjectModuleValue}}
    @type={{@type}}
    @module={{@module}}
    @id={{@id}}
    @object={{@object}}
    @extensions={{extensions}}
    @icon="fa-file-code"
    @label="HTML file"
  />
</template>
