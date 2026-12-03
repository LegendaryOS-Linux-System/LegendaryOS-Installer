import { Show } from 'solid-js';
import { Notice, OptionList, Section, Toggle } from '../components/ui';
import { cfg, net, profiles, setCfg } from '../state';

export default function Profile() {
  const current = () => profiles().find((p) => p.id === cfg.profile);
  return (
    <div class="col">
      <Section title="Profil — warstwy systemu" hint="Pakiety Fedory dokładane jako warstwa niezmiennego obrazu (lpm install); każdą można cofnąć.">
        <OptionList
          items={profiles()}
          selected={(p) => p.id === cfg.profile}
          onSelect={(p) => setCfg('profile', p.id)}
          label={(p) => p.label}
          sub={(p) => p.description}
          tag={(p) => (p.needs_network ? 'wymaga sieci' : undefined)}
        />
        <Show when={current()?.needs_network && !net.online}>
          <Notice kind="warn">Komputer jest offline — warstwa profilu nie zostanie dołożona (instalacja i tak się powiedzie, z ostrzeżeniem).</Notice>
        </Show>
        <Show when={current() && current()!.packages.length > 0}>
          <p class="muted">Pakiety: {current()!.packages.join(', ')}</p>
        </Show>
      </Section>

      <Section title="Narzędzia (/tools)" hint="Opcjonalne, wymagają sieci.">
        <Toggle
          on={cfg.update_tools}
          onChange={(v) => setCfg('update_tools', v)}
          label="Po instalacji zaktualizuj obraz narzędzi /tools (H#, bit i inne)"
        />
        <Show when={cfg.update_tools && !net.online}>
          <Notice kind="warn">Komputer jest offline — narzędzia zostaną takie, jak w obrazie z ISO (instalacja i tak się powiedzie).</Notice>
        </Show>
      </Section>
    </div>
  );
}
