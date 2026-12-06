<script>
import { onMount } from "svelte";
import { mount } from "../lib/captcha.js";
import Hint from "./Hint.svelte";

let { login, action, solved = $bindable(false), handle = $bindable(null) } = $props();

let element = $state();
let broken = $state(false);

const config = $derived(login.auth.captcha);

onMount(() => {
  let live = true;
  let held = null;

  mount(element, config, {
    action,
    language: document.documentElement.lang,
    onchange: (value) => {
      if (live) solved = value;
    },
  })
    .then((started) => {
      held = started;

      if (live) handle = started;
      else started.destroy();
    })
    .catch(() => {
      if (live) broken = true;
    });

  return () => {
    live = false;
    held?.destroy();
    handle = null;
  };
});

$effect(() => {
  if ((login.auth.messages ?? []).some((held) => held.field === "captcha")) handle?.reset();
});
</script>

<div class="captcha" bind:this={element}></div>

{#if broken}
  <span class="field-hint field-hint-bad" role="alert">{login.t("captcha_broken")}</span>
{:else}
  <Hint {login} field="captcha" />
{/if}
