import pageTitle from 'ember-page-title/helpers/page-title';
import BasicDropdownWormhole from 'ember-basic-dropdown/components/basic-dropdown-wormhole';
import Progress from '../components/ui/progress.gjs';
import junctionName from '../utils/junction-name.js';
<template>
  {{pageTitle junctionName}}

  <Progress />

  {{outlet}}

  <BasicDropdownWormhole />
</template>
