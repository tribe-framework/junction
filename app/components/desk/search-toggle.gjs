import Toggle from '../ui/toggle.gjs';

<template>
  <label class="search-toggle">
    <Toggle class="switch-large" @value={{@isOn}} @onToggle={{@onToggle}} />
    Instant search
  </label>
</template>
