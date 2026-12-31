import { LinkTo } from '@ember/routing';

<template>
  <nav class="choices" aria-label="Git & AI">
    <LinkTo @route="desk.git" class="choice">Git</LinkTo>
    <LinkTo @route="desk.claude" class="choice">Claude</LinkTo>
    <LinkTo @route="desk.chatgpt" class="choice">ChatGPT</LinkTo>
  </nav>
</template>
