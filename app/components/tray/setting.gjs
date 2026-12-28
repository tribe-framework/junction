<template>
  <div class="setting">
    <label class="setting-name" for={{@for}}>{{@name}}</label>
    <div class="setting-value">
      {{yield}}
      {{#if @help}}<span class="muted setting-help">{{@help}}</span>{{/if}}
    </div>
  </div>
</template>
