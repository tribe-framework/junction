import BasicDropdown from 'ember-basic-dropdown/components/basic-dropdown';
import { LinkTo } from '@ember/routing';
import { on } from '@ember/modifier';

<template>
  <BasicDropdown @renderInPlace={{true}} @horizontalPosition="right" as |menu|>
    <menu.Trigger
      @htmlTag="button"
      type="button"
      class="text-button"
      aria-owns=""
    >Use with
      <span class="use-with-caret" aria-hidden="true"></span></menu.Trigger>
    <menu.Content class="use-with">
      <LinkTo
        @route="desk.claude"
        class="text-button"
        {{on "click" menu.actions.close}}
      >Claude</LinkTo>
      <LinkTo
        @route="desk.chatgpt"
        class="text-button"
        {{on "click" menu.actions.close}}
      >ChatGPT</LinkTo>
    </menu.Content>
  </BasicDropdown>
</template>
