import Flame from '../logo/flame.gjs';

const year = new Date().getFullYear();

<template>
  <footer class="attribution muted">
    <span><span class="copyleft">&copy;</span> 2019 - {{year}}</span>
    <a
      href="https://tribe-framework.org"
      target="_blank"
      rel="noopener noreferrer"
    >Built with love by
      <Flame @width="20" @color="currentColor" /><span
        class="visually-hidden"
      >Tribe</span></a>
    <a
      href="https://github.com/tribe-framework"
      target="_blank"
      rel="noopener noreferrer"
    >GitHub</a>
  </footer>
</template>
