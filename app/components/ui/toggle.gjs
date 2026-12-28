import { on } from '@ember/modifier';
import { fn } from '@ember/helper';

const toggle = (onToggle, event) => onToggle?.(event.target.checked);

<template>
  <input
    class="switch"
    type="checkbox"
    role="switch"
    checked={{@value}}
    disabled={{@disabled}}
    ...attributes
    {{on "change" (fn toggle @onToggle)}}
  />
</template>
