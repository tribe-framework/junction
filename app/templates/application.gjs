import pageTitle from 'ember-page-title/helpers/page-title';
import BasicDropdownWormhole from 'ember-basic-dropdown/components/basic-dropdown-wormhole';
import Progress from '../components/ui/progress.gjs';
<template>
  {{pageTitle "Junction"}}

  <Progress />

  {{outlet}}

  <BasicDropdownWormhole />
</template>
