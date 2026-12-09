import SingleFile from './single-file.gjs';

const extensions = ['csv'];

<template>
  <SingleFile
    @mutObjectModuleValue={{@mutObjectModuleValue}}
    @type={{@type}}
    @module={{@module}}
    @id={{@id}}
    @object={{@object}}
    @extensions={{extensions}}
    @icon="fa-file-csv"
    @label="CSV file"
  />
</template>
