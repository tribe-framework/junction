const KINDS = { '+': 'diff-added', '-': 'diff-removed', '@': 'diff-place' };

const lines = (text) =>
  text.split('\n').map((line) => ({
    line,
    kind: /^(\+\+\+|---) /.test(line) ? 'diff-file' : KINDS[line[0]],
  }));

<template>
  <pre class="output">{{#each (lines @diff.diff) as |entry|}}<span
        class={{entry.kind}}
      >{{entry.line}}
      </span>{{/each}}</pre>
  {{#if @diff.truncated}}
    <p class="muted">The diff is longer than shown.</p>
  {{/if}}
</template>
