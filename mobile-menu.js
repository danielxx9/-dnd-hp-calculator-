document.addEventListener("DOMContentLoaded", function () {
  var nav = document.querySelector("header nav, .site-nav, .navbar, nav");
  if (!nav) return;

  // Avoid duplicate button
  if (document.querySelector(".mobile-menu-toggle")) return;

  // Wrap link items if needed by adding a class on the nav itself
  nav.classList.add("has-mobile-dropdown");

  var btn = document.createElement("button");
  btn.type = "button";
  btn.className = "mobile-menu-toggle";
  btn.setAttribute("aria-label", "Toggle navigation menu");
  btn.setAttribute("aria-expanded", "false");
  btn.innerHTML = "&#9776; Menu";

  // Place the button right inside the header/nav container
  var brand = nav.querySelector(".brand") || document.querySelector("header .brand");
  if (brand && brand.parentElement === nav) {
    brand.insertAdjacentElement("afterend", btn);
  } else {
    nav.insertAdjacentElement("afterbegin", btn);
  }

  function closeMenu() {
    nav.classList.remove("mobile-nav-open");
    btn.setAttribute("aria-expanded", "false");
    btn.innerHTML = "&#9776; Menu";
  }

  btn.addEventListener("click", function (e) {
    e.stopPropagation();
    var isOpen = nav.classList.toggle("mobile-nav-open");
    btn.setAttribute("aria-expanded", isOpen ? "true" : "false");
    btn.innerHTML = isOpen ? "&#10005; Close" : "&#9776; Menu";
  });

  // Close when clicking a link inside the dropdown
  nav.querySelectorAll("a").forEach(function (link) {
    link.addEventListener("click", closeMenu);
  });

  // Close when clicking outside
  document.addEventListener("click", function (e) {
    if (!nav.contains(e.target)) closeMenu();
  });

  // Close on Escape key
  document.addEventListener("keydown", function (e) {
    if (e.key === "Escape") closeMenu();
  });
});