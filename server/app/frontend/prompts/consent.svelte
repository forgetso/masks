<script>
import Action from "../shared/Action.svelte";
import ClientMark from "../shared/ClientMark.svelte";
import Head from "../shared/Head.svelte";
import Actor from "../shared/Actor.svelte";
import { ranked } from "../lib/scopes.js";

let { login } = $props();

let more = $state(false);

const IDENTITY = new Set(["openid", "profile", "email", "phone", "address"]);

const scopes = $derived(ranked(login.consent?.scopes ?? []));
const all = $derived([...scopes.hot, ...scopes.rest]);
const hot = $derived(new Set(scopes.hot.map(([scope]) => scope)));
const can = $derived(all.filter(([scope]) => !IDENTITY.has(scope)));
const known = $derived(all.filter(([scope]) => IDENTITY.has(scope)));
const audience = $derived(login.consent?.audience ?? []);
const details = $derived(login.consent?.details ?? []);
const client = $derived(login.client?.name ?? "");
const links = $derived(
  [
    ["site", login.t("site", { client })],
    ["terms", login.t("terms")],
    ["privacy", login.t("privacy")],
  ].filter(([key]) => login.client?.[key]),
);
</script>

{#snippet toggle()}
  <button type="button" class="textlink consent-more" aria-expanded={more} onclick={() => (more = !more)}>
    {login.t("more")}
  </button>
{/snippet}

<div class="consent-head">
  <ClientMark client={login.client} />
  <Head {login} title={login.t("title", { client })} />
</div>

{#if login.auth.actor?.card}
  <Actor actor={login.auth.actor.card} signOut={login.t("sign_out")} />
{/if}

<div class="slab consent-grant">
  {#if can.length}
    <section class="consent-group">
      <div class="consent-bar">
        <h2 class="consent-label">{login.t("can")}</h2>
        {@render toggle()}
      </div>
      <ul class="consent-list">
        {#each can as [scope, description] (scope)}
          <li class:consent-hot={hot.has(scope)}>
            {#if description === scope}
              <span class="chip-key">{scope}</span>
            {:else}
              {description}
            {/if}
          </li>
        {/each}
      </ul>
    </section>
  {/if}

  {#if known.length}
    <section class="consent-group">
      <div class="consent-bar">
        <h2 class="consent-label">{login.t("access")}</h2>
        {#if !can.length}
          {@render toggle()}
        {/if}
      </div>
      <ul class="consent-pills">
        {#each known as [scope, description] (scope)}
          <li>{description}</li>
        {/each}
      </ul>
    </section>
  {/if}

  {#if !all.length}
    <div class="consent-bar">
      <p class="empty">{login.t("no_access")}</p>
      {@render toggle()}
    </div>
  {/if}

  {#if audience.length}
    <div class="ledger-row">
      <span class="aside">{login.t("audience", { resources: audience.join(", ") })}</span>
    </div>
  {/if}

  {#if details.length}
    <div class="ledger-row">
      <span class="ledger-label">{login.t("details")}</span>
      <ul class="plain-list">
        {#each details as detail, index (index)}
          <li>
            {detail.label}
            {#if detail.fields.length}
              <dl class="grant-fields">
                {#each detail.fields as [name, value] (name)}
                  <dt>{name}</dt>
                  <dd class="aside-mono">{value}</dd>
                {/each}
              </dl>
            {/if}
          </li>
        {/each}
      </ul>
    </div>
  {/if}
</div>

{#if more}
  <div class="slab">
    <div class="ledger-row">
      <span class="ledger-label">{login.t("scopes")}</span>
      <ul class="grant-scopes">
        {#each all as [scope, description] (scope)}
          <li class="grant-scope">
            <span>{description}</span>
            <span class="chip-key">{scope}</span>
          </li>
        {/each}
      </ul>
    </div>

    {#if login.client?.returnsTo}
      <div class="ledger-row">
        <span class="ledger-label">{login.t("returns_to")}</span>
        <span class="ledger-value aside-mono">{login.client.returnsTo}</span>
      </div>
    {/if}

    {#if links.length}
      <p class="aside client-links">
        {#each links as [key, label] (key)}
          <a class="textlink" href={login.client[key]} rel="noopener noreferrer" target="_blank">{label}</a>
        {/each}
      </p>
    {/if}
  </div>
{/if}

<div class="action-row">
  <Action
    {login}
    grow
    busy={login.loading}
    label={login.t("allow")}
    working={login.t("working")}
    onclick={() => login.submit("consent", { approve: "yes" })}
  />

  <Action
    {login}
    quiet
    fit
    label={login.t("deny")}
    onclick={() => login.submit("decline", {})}
  />
</div>
