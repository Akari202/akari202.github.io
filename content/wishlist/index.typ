#import "@local/akari-macros:0.1.0": *
#show: minimal-setup.with(
  title: "Wishlist",
)

= My sizes
/ Pants:
  / Men's: 30" waist, 34" inseam
  / Women's: size 10 tall generally
/ Shirt:
  / Men's: medium generally
  / Women's: large generally
/ Shoes: men's 11.5 US

#html.div(class: "card")[
  = Wishlist
  #html.div(id: "wishlist-container")[
    Loading items...
  ]
  #html.button(id: "commit-button")[
    Mark Selected as Done
  ]
  #html.div(id: "status")[]
]

#html.script(
  type: "module",
  "
      import { parse, stringify } from \"https://cdn.jsdelivr.net/npm/smol-toml@1.6.1/+esm\";
      const GIST_ID = \"3ec970d9c42fffe562bdec1f828d953e\";
      const FILENAME = \"wishlist.toml\";
      const NETLIFY_ENDPOINT = \"https://timely-tanuki-ee638d.netlify.app\";

      const container = document.getElementById(\"wishlist-container\");
      const commitButton = document.getElementById(\"commit-button\");
      const statusDiv = document.getElementById(\"status\");
      let allWishes = [];

      async function loadWishes() {
        try {
          const res = await fetch(\"https://api.github.com/gists/\" + GIST_ID);
          if (!res.ok) throw new Error(\"Could not fetch Gist.\");
          const data = await res.json();
          const content = data.files[FILENAME].content;

          allWishes = parse(content)[\"wish\"];
          renderList();
        } catch (err) {
          container.innerText = \"Error loading wishlist.\";
          console.error(err);
        }
      }

      function renderList() {
        container.innerHTML = \"\";
        if (allWishes.length === 0) {
          container.innerHTML = \"Wishlist is currently empty.\";
          commitButton.style.display = \"none\";
          return;
        }

        allWishes.forEach((wish, index) => {
          const label = document.createElement(\"label\");
          label.className = \"wish-item\";
          const isClaimed = wish[\"claimed\"] === true;
          const itemColor = isClaimed ? \"grey\" : \"inherit\";
          const isDisabled = isClaimed ? \"disabled checked\" : \"\";

          const noteHtml = wish[\"note\"]
            ? `<div class=\"wish-note\" style=\"font-size: 0.85em; margin-left: 50px;\">${wish[\"note\"]}</div>`
            : \"\";

          label.innerHTML = `
      <div style=\"color: ${itemColor}\">
        <input type=\"checkbox\" class=\"wish-check\" data-index=\"${index}\" ${isDisabled}>
        <span>${wish[\"name\"]}</span>
        ${noteHtml}
      </div>`;

          container.appendChild(label);
        });
      }

      commitButton.onclick = async () => {
        const selected = [...document.querySelectorAll(\".wish-check:checked\")]
            .map((checkbox) => Number(checkbox.dataset.index))
            .filter((index) => allWishes[index]?.claimed !== true);

        if (selected.length === 0) {
          statusDiv.innerText = \"Please select at least one item.\";
          return;
        }

        if (!confirm(\"Checking off items cannot be undone.\")) {
          return;
        }
        commitButton.disabled = true;
        commitButton.innerText = \"Updating...\";

        const updatedWishes = allWishes.map((wish, index) =>
          selected.includes(index) ? { ...wish, claimed: true } : wish
        );

        statusDiv.innerText = \"Connecting to Netlify...\";
 
        try {
          const response = await fetch(NETLIFY_ENDPOINT + \"/.netlify/functions/updateGist\", {
            method: \"POST\",
            headers: { \"Content-Type\": \"application/json\" },
            body: JSON.stringify({
              filename: FILENAME,
              gistId: GIST_ID,
              content: stringify({ wish: updatedWishes }),
            }),
          });

          if (!response.ok) throw new Error(\"Update failed\");
          allWishes = updatedWishes;
          statusDiv.innerText = \"Success! List updated.\";
          renderList();
        } catch (err) {
          statusDiv.innerText = \"Could not update list.\";
          console.error(err);
        } finally {
          commitButton.disabled = false;
          commitButton.innerText = \"Mark Selected as Done\";
        }
      };

      loadWishes();
",
)
