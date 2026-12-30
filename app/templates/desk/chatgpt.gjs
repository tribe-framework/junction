import pageTitle from 'ember-page-title/helpers/page-title';
import Assistant from '../../components/tools/assistant.gjs';
<template>
  {{pageTitle "Use with ChatGPT"}}
  <Assistant
    @name="ChatGPT"
    @app="Codex"
    @settings="https://chatgpt.com/plugins"
    @place="Plugins"
    @steps="add a custom MCP server with this address and choose OAuth."
  />
</template>
