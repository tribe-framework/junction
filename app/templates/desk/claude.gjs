import pageTitle from 'ember-page-title/helpers/page-title';
import Assistant from '../../components/tools/assistant.gjs';
<template>
  {{pageTitle "Use with Claude"}}
  <Assistant
    @name="Claude"
    @app="Claude Code"
    @settings="https://claude.ai/customize/connectors"
    @place="Connectors"
    @steps="add a custom connector with this address and choose OAuth."
  />
</template>
