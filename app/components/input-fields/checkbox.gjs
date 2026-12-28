import { fn, get } from '@ember/helper';
import Toggle from '../ui/toggle.gjs';

<template>
  <Toggle
    id={{@inputId}}
    @value={{get @values @field.input_slug}}
    @onToggle={{fn @onChange @field.input_slug}}
  />
</template>
