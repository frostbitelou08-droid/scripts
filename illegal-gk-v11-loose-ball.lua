-- Goalkeeper adapter for the Illegal Soccer bot.
-- Modified 2026-12-27: high catches, small-box rush recovery, wider pass coverage and loose-ball pursuit without camera lock.
-- Adapted from AkiraDev's Illegal Soccer Hub, revision 07340844e3bb93b21fba819ce8d53720ba650694.
-- Original: https://github.com/akiradv/scriptsroblox/blob/07340844e3bb93b21fba819ce8d53720ba650694/scripts/illegal.lua
-- Changes: standalone goalkeeper module, lifecycle hooks, camera, movement limits, and goalkeeper eligibility.
-- This adapted source is distributed under the GNU Affero General Public License v3.
--[==[
                    GNU AFFERO GENERAL PUBLIC LICENSE
                       Version 3, 19 November 2007

 Copyright (C) 2007 Free Software Foundation, Inc. <https://fsf.org/>
 Everyone is permitted to copy and distribute verbatim copies
 of this license document, but changing it is not allowed.

                            Preamble

  The GNU Affero General Public License is a free, copyleft license for
software and other kinds of works, specifically designed to ensure
cooperation with the community in the case of network server software.

  The licenses for most software and other practical works are designed
to take away your freedom to share and change the works.  By contrast,
our General Public Licenses are intended to guarantee your freedom to
share and change all versions of a program--to make sure it remains free
software for all its users.

  When we speak of free software, we are referring to freedom, not
price.  Our General Public Licenses are designed to make sure that you
have the freedom to distribute copies of free software (and charge for
them if you wish), that you receive source code or can get it if you
want it, that you can change the software or use pieces of it in new
free programs, and that you know you can do these things.

  Developers that use our General Public Licenses protect your rights
with two steps: (1) assert copyright on the software, and (2) offer
you this License which gives you legal permission to copy, distribute
and/or modify the software.

  A secondary benefit of defending all users' freedom is that
improvements made in alternate versions of the program, if they
receive widespread use, become available for other developers to
incorporate.  Many developers of free software are heartened and
encouraged by the resulting cooperation.  However, in the case of
software used on network servers, this result may fail to come about.
The GNU General Public License permits making a modified version and
letting the public access it on a server without ever releasing its
source code to the public.

  The GNU Affero General Public License is designed specifically to
ensure that, in such cases, the modified source code becomes available
to the community.  It requires the operator of a network server to
provide the source code of the modified version running there to the
users of that server.  Therefore, public use of a modified version, on
a publicly accessible server, gives the public access to the source
code of the modified version.

  An older license, called the Affero General Public License and
published by Affero, was designed to accomplish similar goals.  This is
a different license, not a version of the Affero GPL, but Affero has
released a new version of the Affero GPL which permits relicensing under
this license.

  The precise terms and conditions for copying, distribution and
modification follow.

                       TERMS AND CONDITIONS

  0. Definitions.

  "This License" refers to version 3 of the GNU Affero General Public License.

  "Copyright" also means copyright-like laws that apply to other kinds of
works, such as semiconductor masks.

  "The Program" refers to any copyrightable work licensed under this
License.  Each licensee is addressed as "you".  "Licensees" and
"recipients" may be individuals or organizations.

  To "modify" a work means to copy from or adapt all or part of the work
in a fashion requiring copyright permission, other than the making of an
exact copy.  The resulting work is called a "modified version" of the
earlier work or a work "based on" the earlier work.

  A "covered work" means either the unmodified Program or a work based
on the Program.

  To "propagate" a work means to do anything with it that, without
permission, would make you directly or secondarily liable for
infringement under applicable copyright law, except executing it on a
computer or modifying a private copy.  Propagation includes copying,
distribution (with or without modification), making available to the
public, and in some countries other activities as well.

  To "convey" a work means any kind of propagation that enables other
parties to make or receive copies.  Mere interaction with a user through
a computer network, with no transfer of a copy, is not conveying.

  An interactive user interface displays "Appropriate Legal Notices"
to the extent that it includes a convenient and prominently visible
feature that (1) displays an appropriate copyright notice, and (2)
tells the user that there is no warranty for the work (except to the
extent that warranties are provided), that licensees may convey the
work under this License, and how to view a copy of this License.  If
the interface presents a list of user commands or options, such as a
menu, a prominent item in the list meets this criterion.

  1. Source Code.

  The "source code" for a work means the preferred form of the work
for making modifications to it.  "Object code" means any non-source
form of a work.

  A "Standard Interface" means an interface that either is an official
standard defined by a recognized standards body, or, in the case of
interfaces specified for a particular programming language, one that
is widely used among developers working in that language.

  The "System Libraries" of an executable work include anything, other
than the work as a whole, that (a) is included in the normal form of
packaging a Major Component, but which is not part of that Major
Component, and (b) serves only to enable use of the work with that
Major Component, or to implement a Standard Interface for which an
implementation is available to the public in source code form.  A
"Major Component", in this context, means a major essential component
(kernel, window system, and so on) of the specific operating system
(if any) on which the executable work runs, or a compiler used to
produce the work, or an object code interpreter used to run it.

  The "Corresponding Source" for a work in object code form means all
the source code needed to generate, install, and (for an executable
work) run the object code and to modify the work, including scripts to
control those activities.  However, it does not include the work's
System Libraries, or general-purpose tools or generally available free
programs which are used unmodified in performing those activities but
which are not part of the work.  For example, Corresponding Source
includes interface definition files associated with source files for
the work, and the source code for shared libraries and dynamically
linked subprograms that the work is specifically designed to require,
such as by intimate data communication or control flow between those
subprograms and other parts of the work.

  The Corresponding Source need not include anything that users
can regenerate automatically from other parts of the Corresponding
Source.

  The Corresponding Source for a work in source code form is that
same work.

  2. Basic Permissions.

  All rights granted under this License are granted for the term of
copyright on the Program, and are irrevocable provided the stated
conditions are met.  This License explicitly affirms your unlimited
permission to run the unmodified Program.  The output from running a
covered work is covered by this License only if the output, given its
content, constitutes a covered work.  This License acknowledges your
rights of fair use or other equivalent, as provided by copyright law.

  You may make, run and propagate covered works that you do not
convey, without conditions so long as your license otherwise remains
in force.  You may convey covered works to others for the sole purpose
of having them make modifications exclusively for you, or provide you
with facilities for running those works, provided that you comply with
the terms of this License in conveying all material for which you do
not control copyright.  Those thus making or running the covered works
for you must do so exclusively on your behalf, under your direction
and control, on terms that prohibit them from making any copies of
your copyrighted material outside their relationship with you.

  Conveying under any other circumstances is permitted solely under
the conditions stated below.  Sublicensing is not allowed; section 10
makes it unnecessary.

  3. Protecting Users' Legal Rights From Anti-Circumvention Law.

  No covered work shall be deemed part of an effective technological
measure under any applicable law fulfilling obligations under article
11 of the WIPO copyright treaty adopted on 20 December 1996, or
similar laws prohibiting or restricting circumvention of such
measures.

  When you convey a covered work, you waive any legal power to forbid
circumvention of technological measures to the extent such circumvention
is effected by exercising rights under this License with respect to
the covered work, and you disclaim any intention to limit operation or
modification of the work as a means of enforcing, against the work's
users, your or third parties' legal rights to forbid circumvention of
technological measures.

  4. Conveying Verbatim Copies.

  You may convey verbatim copies of the Program's source code as you
receive it, in any medium, provided that you conspicuously and
appropriately publish on each copy an appropriate copyright notice;
keep intact all notices stating that this License and any
non-permissive terms added in accord with section 7 apply to the code;
keep intact all notices of the absence of any warranty; and give all
recipients a copy of this License along with the Program.

  You may charge any price or no price for each copy that you convey,
and you may offer support or warranty protection for a fee.

  5. Conveying Modified Source Versions.

  You may convey a work based on the Program, or the modifications to
produce it from the Program, in the form of source code under the
terms of section 4, provided that you also meet all of these conditions:

    a) The work must carry prominent notices stating that you modified
    it, and giving a relevant date.

    b) The work must carry prominent notices stating that it is
    released under this License and any conditions added under section
    7.  This requirement modifies the requirement in section 4 to
    "keep intact all notices".

    c) You must license the entire work, as a whole, under this
    License to anyone who comes into possession of a copy.  This
    License will therefore apply, along with any applicable section 7
    additional terms, to the whole of the work, and all its parts,
    regardless of how they are packaged.  This License gives no
    permission to license the work in any other way, but it does not
    invalidate such permission if you have separately received it.

    d) If the work has interactive user interfaces, each must display
    Appropriate Legal Notices; however, if the Program has interactive
    interfaces that do not display Appropriate Legal Notices, your
    work need not make them do so.

  A compilation of a covered work with other separate and independent
works, which are not by their nature extensions of the covered work,
and which are not combined with it such as to form a larger program,
in or on a volume of a storage or distribution medium, is called an
"aggregate" if the compilation and its resulting copyright are not
used to limit the access or legal rights of the compilation's users
beyond what the individual works permit.  Inclusion of a covered work
in an aggregate does not cause this License to apply to the other
parts of the aggregate.

  6. Conveying Non-Source Forms.

  You may convey a covered work in object code form under the terms
of sections 4 and 5, provided that you also convey the
machine-readable Corresponding Source under the terms of this License,
in one of these ways:

    a) Convey the object code in, or embodied in, a physical product
    (including a physical distribution medium), accompanied by the
    Corresponding Source fixed on a durable physical medium
    customarily used for software interchange.

    b) Convey the object code in, or embodied in, a physical product
    (including a physical distribution medium), accompanied by a
    written offer, valid for at least three years and valid for as
    long as you offer spare parts or customer support for that product
    model, to give anyone who possesses the object code either (1) a
    copy of the Corresponding Source for all the software in the
    product that is covered by this License, on a durable physical
    medium customarily used for software interchange, for a price no
    more than your reasonable cost of physically performing this
    conveying of source, or (2) access to copy the
    Corresponding Source from a network server at no charge.

    c) Convey individual copies of the object code with a copy of the
    written offer to provide the Corresponding Source.  This
    alternative is allowed only occasionally and noncommercially, and
    only if you received the object code with such an offer, in accord
    with subsection 6b.

    d) Convey the object code by offering access from a designated
    place (gratis or for a charge), and offer equivalent access to the
    Corresponding Source in the same way through the same place at no
    further charge.  You need not require recipients to copy the
    Corresponding Source along with the object code.  If the place to
    copy the object code is a network server, the Corresponding Source
    may be on a different server (operated by you or a third party)
    that supports equivalent copying facilities, provided you maintain
    clear directions next to the object code saying where to find the
    Corresponding Source.  Regardless of what server hosts the
    Corresponding Source, you remain obligated to ensure that it is
    available for as long as needed to satisfy these requirements.

    e) Convey the object code using peer-to-peer transmission, provided
    you inform other peers where the object code and Corresponding
    Source of the work are being offered to the general public at no
    charge under subsection 6d.

  A separable portion of the object code, whose source code is excluded
from the Corresponding Source as a System Library, need not be
included in conveying the object code work.

  A "User Product" is either (1) a "consumer product", which means any
tangible personal property which is normally used for personal, family,
or household purposes, or (2) anything designed or sold for incorporation
into a dwelling.  In determining whether a product is a consumer product,
doubtful cases shall be resolved in favor of coverage.  For a particular
product received by a particular user, "normally used" refers to a
typical or common use of that class of product, regardless of the status
of the particular user or of the way in which the particular user
actually uses, or expects or is expected to use, the product.  A product
is a consumer product regardless of whether the product has substantial
commercial, industrial or non-consumer uses, unless such uses represent
the only significant mode of use of the product.

  "Installation Information" for a User Product means any methods,
procedures, authorization keys, or other information required to install
and execute modified versions of a covered work in that User Product from
a modified version of its Corresponding Source.  The information must
suffice to ensure that the continued functioning of the modified object
code is in no case prevented or interfered with solely because
modification has been made.

  If you convey an object code work under this section in, or with, or
specifically for use in, a User Product, and the conveying occurs as
part of a transaction in which the right of possession and use of the
User Product is transferred to the recipient in perpetuity or for a
fixed term (regardless of how the transaction is characterized), the
Corresponding Source conveyed under this section must be accompanied
by the Installation Information.  But this requirement does not apply
if neither you nor any third party retains the ability to install
modified object code on the User Product (for example, the work has
been installed in ROM).

  The requirement to provide Installation Information does not include a
requirement to continue to provide support service, warranty, or updates
for a work that has been modified or installed by the recipient, or for
the User Product in which it has been modified or installed.  Access to a
network may be denied when the modification itself materially and
adversely affects the operation of the network or violates the rules and
protocols for communication across the network.

  Corresponding Source conveyed, and Installation Information provided,
in accord with this section must be in a format that is publicly
documented (and with an implementation available to the public in
source code form), and must require no special password or key for
unpacking, reading or copying.

  7. Additional Terms.

  "Additional permissions" are terms that supplement the terms of this
License by making exceptions from one or more of its conditions.
Additional permissions that are applicable to the entire Program shall
be treated as though they were included in this License, to the extent
that they are valid under applicable law.  If additional permissions
apply only to part of the Program, that part may be used separately
under those permissions, but the entire Program remains governed by
this License without regard to the additional permissions.

  When you convey a copy of a covered work, you may at your option
remove any additional permissions from that copy, or from any part of
it.  (Additional permissions may be written to require their own
removal in certain cases when you modify the work.)  You may place
additional permissions on material, added by you to a covered work,
for which you have or can give appropriate copyright permission.

  Notwithstanding any other provision of this License, for material you
add to a covered work, you may (if authorized by the copyright holders of
that material) supplement the terms of this License with terms:

    a) Disclaiming warranty or limiting liability differently from the
    terms of sections 15 and 16 of this License; or

    b) Requiring preservation of specified reasonable legal notices or
    author attributions in that material or in the Appropriate Legal
    Notices displayed by works containing it; or

    c) Prohibiting misrepresentation of the origin of that material, or
    requiring that modified versions of such material be marked in
    reasonable ways as different from the original version; or

    d) Limiting the use for publicity purposes of names of licensors or
    authors of the material; or

    e) Declining to grant rights under trademark law for use of some
    trade names, trademarks, or service marks; or

    f) Requiring indemnification of licensors and authors of that
    material by anyone who conveys the material (or modified versions of
    it) with contractual assumptions of liability to the recipient, for
    any liability that these contractual assumptions directly impose on
    those licensors and authors.

  All other non-permissive additional terms are considered "further
restrictions" within the meaning of section 10.  If the Program as you
received it, or any part of it, contains a notice stating that it is
governed by this License along with a term that is a further
restriction, you may remove that term.  If a license document contains
a further restriction but permits relicensing or conveying under this
License, you may add to a covered work material governed by the terms
of that license document, provided that the further restriction does
not survive such relicensing or conveying.

  If you add terms to a covered work in accord with this section, you
must place, in the relevant source files, a statement of the
additional terms that apply to those files, or a notice indicating
where to find the applicable terms.

  Additional terms, permissive or non-permissive, may be stated in the
form of a separately written license, or stated as exceptions;
the above requirements apply either way.

  8. Termination.

  You may not propagate or modify a covered work except as expressly
provided under this License.  Any attempt otherwise to propagate or
modify it is void, and will automatically terminate your rights under
this License (including any patent licenses granted under the third
paragraph of section 11).

  However, if you cease all violation of this License, then your
license from a particular copyright holder is reinstated (a)
provisionally, unless and until the copyright holder explicitly and
finally terminates your license, and (b) permanently, if the copyright
holder fails to notify you of the violation by some reasonable means
prior to 60 days after the cessation.

  Moreover, your license from a particular copyright holder is
reinstated permanently if the copyright holder notifies you of the
violation by some reasonable means, this is the first time you have
received notice of violation of this License (for any work) from that
copyright holder, and you cure the violation prior to 30 days after
your receipt of the notice.

  Termination of your rights under this section does not terminate the
licenses of parties who have received copies or rights from you under
this License.  If your rights have been terminated and not permanently
reinstated, you do not qualify to receive new licenses for the same
material under section 10.

  9. Acceptance Not Required for Having Copies.

  You are not required to accept this License in order to receive or
run a copy of the Program.  Ancillary propagation of a covered work
occurring solely as a consequence of using peer-to-peer transmission
to receive a copy likewise does not require acceptance.  However,
nothing other than this License grants you permission to propagate or
modify any covered work.  These actions infringe copyright if you do
not accept this License.  Therefore, by modifying or propagating a
covered work, you indicate your acceptance of this License to do so.

  10. Automatic Licensing of Downstream Recipients.

  Each time you convey a covered work, the recipient automatically
receives a license from the original licensors, to run, modify and
propagate that work, subject to this License.  You are not responsible
for enforcing compliance by third parties with this License.

  An "entity transaction" is a transaction transferring control of an
organization, or substantially all assets of one, or subdividing an
organization, or merging organizations.  If propagation of a covered
work results from an entity transaction, each party to that
transaction who receives a copy of the work also receives whatever
licenses to the work the party's predecessor in interest had or could
give under the previous paragraph, plus a right to possession of the
Corresponding Source of the work from the predecessor in interest, if
the predecessor has it or can get it with reasonable efforts.

  You may not impose any further restrictions on the exercise of the
rights granted or affirmed under this License.  For example, you may
not impose a license fee, royalty, or other charge for exercise of
rights granted under this License, and you may not initiate litigation
(including a cross-claim or counterclaim in a lawsuit) alleging that
any patent claim is infringed by making, using, selling, offering for
sale, or importing the Program or any portion of it.

  11. Patents.

  A "contributor" is a copyright holder who authorizes use under this
License of the Program or a work on which the Program is based.  The
work thus licensed is called the contributor's "contributor version".

  A contributor's "essential patent claims" are all patent claims
owned or controlled by the contributor, whether already acquired or
hereafter acquired, that would be infringed by some manner, permitted
by this License, of making, using, or selling its contributor version,
but do not include claims that would be infringed only as a
consequence of further modification of the contributor version.  For
purposes of this definition, "control" includes the right to grant
patent sublicenses in a manner consistent with the requirements of
this License.

  Each contributor grants you a non-exclusive, worldwide, royalty-free
patent license under the contributor's essential patent claims, to
make, use, sell, offer for sale, import and otherwise run, modify and
propagate the contents of its contributor version.

  In the following three paragraphs, a "patent license" is any express
agreement or commitment, however denominated, not to enforce a patent
(such as an express permission to practice a patent or covenant not to
sue for patent infringement).  To "grant" such a patent license to a
party means to make such an agreement or commitment not to enforce a
patent against the party.

  If you convey a covered work, knowingly relying on a patent license,
and the Corresponding Source of the work is not available for anyone
to copy, free of charge and under the terms of this License, through a
publicly available network server or other readily accessible means,
then you must either (1) cause the Corresponding Source to be so
available, or (2) arrange to deprive yourself of the benefit of the
patent license for this particular work, or (3) arrange, in a manner
consistent with the requirements of this License, to extend the patent
license to downstream recipients.  "Knowingly relying" means you have
actual knowledge that, but for the patent license, your conveying the
covered work in a country, or your recipient's use of the covered work
in a country, would infringe one or more identifiable patents in that
country that you have reason to believe are valid.

  If, pursuant to or in connection with a single transaction or
arrangement, you convey, or propagate by procuring conveyance of, a
covered work, and grant a patent license to some of the parties
receiving the covered work authorizing them to use, propagate, modify
or convey a specific copy of the covered work, then the patent license
you grant is automatically extended to all recipients of the covered
work and works based on it.

  A patent license is "discriminatory" if it does not include within
the scope of its coverage, prohibits the exercise of, or is
conditioned on the non-exercise of one or more of the rights that are
specifically granted under this License.  You may not convey a covered
work if you are a party to an arrangement with a third party that is
in the business of distributing software, under which you make payment
to the third party based on the extent of your activity of conveying
the work, and under which the third party grants, to any of the
parties who would receive the covered work from you, a discriminatory
patent license (a) in connection with copies of the covered work
conveyed by you (or copies made from those copies), or (b) primarily
for and in connection with specific products or compilations that
contain the covered work, unless you entered into that arrangement,
or that patent license was granted, prior to 28 March 2007.

  Nothing in this License shall be construed as excluding or limiting
any implied license or other defenses to infringement that may
otherwise be available to you under applicable patent law.

  12. No Surrender of Others' Freedom.

  If conditions are imposed on you (whether by court order, agreement or
otherwise) that contradict the conditions of this License, they do not
excuse you from the conditions of this License.  If you cannot convey a
covered work so as to satisfy simultaneously your obligations under this
License and any other pertinent obligations, then as a consequence you may
not convey it at all.  For example, if you agree to terms that obligate you
to collect a royalty for further conveying from those to whom you convey
the Program, the only way you could satisfy both those terms and this
License would be to refrain entirely from conveying the Program.

  13. Remote Network Interaction; Use with the GNU General Public License.

  Notwithstanding any other provision of this License, if you modify the
Program, your modified version must prominently offer all users
interacting with it remotely through a computer network (if your version
supports such interaction) an opportunity to receive the Corresponding
Source of your version by providing access to the Corresponding Source
from a network server at no charge, through some standard or customary
means of facilitating copying of software.  This Corresponding Source
shall include the Corresponding Source for any work covered by version 3
of the GNU General Public License that is incorporated pursuant to the
following paragraph.

  Notwithstanding any other provision of this License, you have
permission to link or combine any covered work with a work licensed
under version 3 of the GNU General Public License into a single
combined work, and to convey the resulting work.  The terms of this
License will continue to apply to the part which is the covered work,
but the work with which it is combined will remain governed by version
3 of the GNU General Public License.

  14. Revised Versions of this License.

  The Free Software Foundation may publish revised and/or new versions of
the GNU Affero General Public License from time to time.  Such new versions
will be similar in spirit to the present version, but may differ in detail to
address new problems or concerns.

  Each version is given a distinguishing version number.  If the
Program specifies that a certain numbered version of the GNU Affero General
Public License "or any later version" applies to it, you have the
option of following the terms and conditions either of that numbered
version or of any later version published by the Free Software
Foundation.  If the Program does not specify a version number of the
GNU Affero General Public License, you may choose any version ever published
by the Free Software Foundation.

  If the Program specifies that a proxy can decide which future
versions of the GNU Affero General Public License can be used, that proxy's
public statement of acceptance of a version permanently authorizes you
to choose that version for the Program.

  Later license versions may give you additional or different
permissions.  However, no additional obligations are imposed on any
author or copyright holder as a result of your choosing to follow a
later version.

  15. Disclaimer of Warranty.

  THERE IS NO WARRANTY FOR THE PROGRAM, TO THE EXTENT PERMITTED BY
APPLICABLE LAW.  EXCEPT WHEN OTHERWISE STATED IN WRITING THE COPYRIGHT
HOLDERS AND/OR OTHER PARTIES PROVIDE THE PROGRAM "AS IS" WITHOUT WARRANTY
OF ANY KIND, EITHER EXPRESSED OR IMPLIED, INCLUDING, BUT NOT LIMITED TO,
THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR
PURPOSE.  THE ENTIRE RISK AS TO THE QUALITY AND PERFORMANCE OF THE PROGRAM
IS WITH YOU.  SHOULD THE PROGRAM PROVE DEFECTIVE, YOU ASSUME THE COST OF
ALL NECESSARY SERVICING, REPAIR OR CORRECTION.

  16. Limitation of Liability.

  IN NO EVENT UNLESS REQUIRED BY APPLICABLE LAW OR AGREED TO IN WRITING
WILL ANY COPYRIGHT HOLDER, OR ANY OTHER PARTY WHO MODIFIES AND/OR CONVEYS
THE PROGRAM AS PERMITTED ABOVE, BE LIABLE TO YOU FOR DAMAGES, INCLUDING ANY
GENERAL, SPECIAL, INCIDENTAL OR CONSEQUENTIAL DAMAGES ARISING OUT OF THE
USE OR INABILITY TO USE THE PROGRAM (INCLUDING BUT NOT LIMITED TO LOSS OF
DATA OR DATA BEING RENDERED INACCURATE OR LOSSES SUSTAINED BY YOU OR THIRD
PARTIES OR A FAILURE OF THE PROGRAM TO OPERATE WITH ANY OTHER PROGRAMS),
EVEN IF SUCH HOLDER OR OTHER PARTY HAS BEEN ADVISED OF THE POSSIBILITY OF
SUCH DAMAGES.

  17. Interpretation of Sections 15 and 16.

  If the disclaimer of warranty and limitation of liability provided
above cannot be given local legal effect according to their terms,
reviewing courts shall apply local law that most closely approximates
an absolute waiver of all civil liability in connection with the
Program, unless a warranty or assumption of liability accompanies a
copy of the Program in return for a fee.

                     END OF TERMS AND CONDITIONS

            How to Apply These Terms to Your New Programs

  If you develop a new program, and you want it to be of the greatest
possible use to the public, the best way to achieve this is to make it
free software which everyone can redistribute and change under these terms.

  To do so, attach the following notices to the program.  It is safest
to attach them to the start of each source file to most effectively
state the exclusion of warranty; and each file should have at least
the "copyright" line and a pointer to where the full notice is found.

    <one line to give the program's name and a brief idea of what it does.>
    Copyright (C) <year>  <name of author>

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU Affero General Public License as published
    by the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU Affero General Public License for more details.

    You should have received a copy of the GNU Affero General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>.

Also add information on how to contact you by electronic and paper mail.

  If your software can interact with users remotely through a computer
network, you should also make sure that it provides a way for users to
get its source.  For example, if your program is a web application, its
interface could display a "Source" link that leads users to an archive
of the code.  There are many ways you could offer source, and different
solutions will be better for different programs; see section 13 for the
specific requirements.

  You should also get your employer (if you work as a programmer) or school,
if any, to sign a "copyright disclaimer" for the program, if necessary.
For more information on this, and how to apply and follow the GNU AGPL, see
<https://www.gnu.org/licenses/>.

]==]
local IS_LocalPlayer=game:GetService("Players").LocalPlayer
local IS_Workspace=game:GetService("Workspace")
local IS_ReplicatedStorage=game:GetService("ReplicatedStorage")
local IS_RunService=game:GetService("RunService")
local IS_UserInput=game:GetService("UserInputService")
local IS_Running=true
local IS_Connections={}
local IS_Tune={ObstacleRange=3.2,ObstaclePush=0.45,ObstacleRefresh=0.5,SafeDepthMargin=1.4,SafeDepthRefresh=0.5,TargetStandoff=1.1,StuckSample=0.6,StuckMove=0.4,StuckPush=0.45,StuckProbe=4,ExclusionRefresh=0.1}
local function IS_Track(connection) table.insert(IS_Connections,connection) return connection end
local function IS_Notify(title,content) warn("[Auto GK] "..tostring(title)..": "..tostring(content)) end
local function IS_Root(character)
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function IS_Humanoid(character)
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function IS_Require(obj)
    local ok, value = pcall(require, obj)
    if ok then return value end
    local done, spawnedOk, spawnedValue = false, false, nil
    task.spawn(function()
        spawnedOk, spawnedValue = pcall(require, obj)
        done = true
    end)
    local deadline = os.clock() + 30
    while not done and os.clock() < deadline do task.wait(0.02) end
    if done and spawnedOk then return spawnedValue end
    return nil
end

local function IS_LoadModule(path)
    local obj = IS_ReplicatedStorage
    for name in string.gmatch(path, "[^%.]+") do
        local child = obj:FindFirstChild(name)
        if not child then
            child = obj:WaitForChild(name, 10)
        end
        if not child then return nil end
        obj = child
    end
    local result = IS_Require(obj)
    if type(result) == "table" then return result end
    return nil
end

local IS_M={}
local IS_Barricades = { at = 0, list = {} }

local function IS_BarricadeParts()
    local now = os.clock()
    if now - IS_Barricades.at < IS_Tune.ObstacleRefresh then return IS_Barricades.list end
    IS_Barricades.at = now
    local list = {}
    local module = IS_M.BarricadeStrikes
    if module and type(module.GetReplicatedBoundaryParts) == "function" then
        pcall(function()
            local parts = module.GetReplicatedBoundaryParts()
            if type(parts) == "table" then
                for _, part in ipairs(parts) do
                    if part and part.Parent then list[#list + 1] = part end
                end
            end
        end)
    end
    IS_Barricades.list = list
    return list
end


local GK = { Enabled = false, Detail = "", Loaded = false }
local GKM = {}
local GKS = {
    nextActionAt = 0, nextPlanAt = 0, nextJumpAt = 0,
    controller = nil, lockName = nil, lockHeld = false, leaseId = 0,
    lastFrame = nil, jump = nil, queueEstimate = 0.05,
    moveOwned = nil, moveChar = nil, manualUntil = 0, manualMoveUntil = 0,
    pending = nil, wasKeeper = false,
    rushKey = nil, rushSince = 0, rushScan = 0, rushSeen = 0,
    posTarget = nil, posKey = nil, posActive = false,
    coverFrame = nil, coverNext = 0, allowPositioning = false,
    lastPosFrame = nil, ballSignature = nil,
    lastBallHeight = 0, lastLateralGap = 0, coverPressing = false,
    pushUntil = 0, pushSide = nil, stuckAt = 0, stuckPos = nil,
    detourSide = nil, detourUntil = 0,
    lastReapply = 0,
}

GKS.allowed = false
local GK_DirectionToken = {
    forward = "F", left = "L", right = "R",
    leftForward = "LF", rightForward = "RF",
    back = "B", leftBack = "LB", rightBack = "RB",
}

local GKCfg = {
    highJumps = true, jumpDive = true, diveFilter = "auto", backRecovery = true,
    diveWindow = 1.25, sampleStep = 0.01, goalBuffer = 0.015,
    planRate = 18, urgentRate = 45, urgentWindow = 0.75,
    positionAssist = true, preShotCover = true, manualFirst = true, homeDepth = 8,
    closeRush = true, rushRange = 11, rushCloseRange = 8, rushBoxRange = 17,
    rushAlignMin = 0.68, rushAlignWeight = 2.5, rushContactWeight = 0.15,
    rushDepthGuard = 3.0, rushDepthAlign = 0.35,
    rushContactWindow = 0.5, rushBoxContactWindow = 0.7,
    rushPathHorizon = 0.3, rushProbeDistance = 7,
    rushLeadTime = 0.20, rushMaxLateral = 4.5,
    safeDepthPushCap = 4,
    boxDepth = 28, boxDepthMargin = 2, coverRange = 65, lateralStep = 14,
    delayedCap = 18, coverLead = 0.10, coverLeadCap = 2,
    homeStart = 1.2, homeStop = 0.5, airCarrier = true, frameAge = 0.12,
    closeDepthFloor = 3, closeDepthScale = 0.28,
    overheadHeight = 1.5, overheadRange = 9,
    sideFirst = true, sideFirstThreshold = 1.5,
    lateralCommit = 0.68, farLateralFloor = 0.25,
    wideThreshold = 0.55, wideRamp = 0.45, wideLean = 0.6, wideDepthCap = 4,
    idleDrift = 7, closeDrift = 14, closeDepth = 20,
    pressRange = 14, pressGap = 2.5, idlePressGap = 1.5, pressDepthCap = 16,
    comeOutMin = 4, comeOutMax = 12,
    coverMinGap = 2, coverWideMargin = 22,
    coverStop = 0.25, coverStart = 0.7,
    threatStop = 0.35, threatStart = 0.8,
    depthFirstThreshold = 1.4, depthFirstSideScale = 0.2,
    approachDivisor = 1.5, moveResponse = 0.10, targetResponse = 0.10,
    coverTargetResponse = 0.05, targetDeadzone = 0.20, manualGrace = 0.18,
    minMoveFactor = 0.5,
    moveDeadzone = 0.12, threatDeadzone = 0.10, coverDeadzone = 0.10,
    moveRamp = 1.4, recoverRamp = 1.0, escapeRamp = 1.2,
    recoverSideScale = 0.45, lateDepthScale = 0.35,
    turnResetDot = -0.6, avoidKeep = 0.55, avoidBlend = 0.85,
    gaitRate = 2.1, gaitAmount = 0.06, softStopDistance = 0.6,
    manualInputGrace = 0.12, diveContactFloor = 0.03,
    carrierBallGap = 9, pathShoulderScale = 0.4,
    stateGapGrace = 0.40, stateGapRetry = 0.04,
    planBudgetFraction = 0.30, planBudgetFloor = 0.006,
    urgentDelayedCap = 3, urgentSkipAssist = true, refineWinnerAssist = true,
    assistRescue = true, assistRescueCount = 3,
    reapplyMove = true,
    airborneDiveBlock = 0.03, jumpMinHeight = 2.0, jumpMaxLateral = 12.0,
    holdMinClearance = 0.15,
    coverRefresh = 0.05, rushScan = 0.05, rushSeenTimeout = 0.2, rushConfirm = 0.02,
    manualActionGrace = 0.30, jumpCooldown = 0.65, jumpTakeoffRise = 0.035,
    jumpTakeoffDelayMin = 0.015, jumpTakeoffDelayMax = 0.20, jumpRequestTimeout = 0.45,
    plannerSampleMaxAge = 0.09, rejectCooldownFloor = 0.25, stateFutureTolerance = 0.10,
    tiny = 0.0001, tinyTime = 0.000001, half = 0.5,
    boundsMargin = 0.01, boundsCoordScale = 0.000001,
    contactPaddingFloor = 1.25, airHighFraction = 0.25,
    rushAlignFloor = 0.30, rushScoreAlignPenalty = 0.08,
    costHold = -10, costJumpDive = 2, costJump = 0.9, costDive = 1, costRearPenalty = 0.18,
    costDelayWeight = 0.8, costClearanceWeight = 0.7, costTimeWeight = 0.05,
    urgentSampleStep = 0.005, dtClamp = 0.1, defaultDt = 1 / 60,
    coverProbeDistance = 3, shoulderMin = 0.5, moveDotThreshold = 0.99,
    cameraDotThreshold = 0.995, assistImproveMargin = 0.001,
    recoverDepth = 6, recoverDivisor = 1,
    moveMinMagnitude = 0.001, desiredMinMagnitude = 0.005, vectorMinMagnitude = 0.05,
    settleFraction = 0.5, startBuffer = 0.05, coverageDepthSideScale = 0.25,
    lateRemaining = 1.3, midRemaining = 0.65,
    highBallDepthDrop = 2.5, highBallDepthMin = 3.5, highBallHeight = 5,
    halfWidthInset = 2, pressSideInset = 1, coverSideInset = 1.5,
    centralityWidthPad = 6, jumpQueueBlend = 0.7, jumpQueueNew = 0.3,
    pathTravelMin = 0.001, reapplyMinMagnitude = 0.001, stopDotThreshold = 0.99, unstickMinMove = 0.6,
    boxDepthLow = -1, boxDepthHighPad = 6,
    pathDepthLow = -8, pathDepthHighPad = 10, pathSidePad = 7,
    carrierVerticalSpeed = 6, carrierCloseMin = 0.15,
    carrierFacing = 0.4, carrierClosing = 1, carrierRunAway = 4,
    sortDelayWeight = 0.2, sortJumpDivePenalty = 0.10,
    delayCandidates = { 0.05, 0.10, 0.20, 0.30 },
    jumpDiveAges = { 0.10, 0.18, 0.26, 0.34, 0.42 },
    rushDirections = { "forward", "leftForward", "left", "leftBack", "rightForward", "right", "rightBack", "back" },
    filterForwardMin = 0.9, filterSideMax = -0.35, filterSideMin = 0.35, filterSidesMin = 0.35,
    jumpVelocityMin = 1, passedDepth = -1, landingEpsilon = 1e-6,
    delayCandidateEpsilon = 0.005, rushSampleStep = 0.01, pathSampleStep = 0.05,
    divePathMin = 0.05, idleSpeed = 2,
    urgentAlphaRemaining = 0.35, midDepthScale = 0.6, settleCap = 0.15,
    idleRetry = 0.1, rushRestoreMin = 0.01,
    emergencyRange = 11, emergencyEta = 0.30, sidestepScale = 0.85,
    emergencyHeightMargin = 2, approachSpeed = 2, approachMargin = 4, approachMaxDepth = 32,
    detourStep = 3.2, detourMinFree = 1.5, detourHold = 0.45,
    ownCrossingHorizon = 1.6, ownCrossingStep = 0.03, ownCrossingLead = 0.10,
    ownCrossingPreferDepth = 14, ownCrossingHeight = 6, volleyAllowDepth = 24,
    diveBypassEta = 0.3, diveBypassRange = 6,
}

local GK_RP = RaycastParams.new()
GK_RP.FilterType = Enum.RaycastFilterType.Exclude
GK_RP.RespectCanCollide = true

local GK_BarrierRP = RaycastParams.new()
GK_BarrierRP.FilterType = Enum.RaycastFilterType.Include
GK_BarrierRP.RespectCanCollide = false

local GK_SafeDepth = { at = 0, goal = nil, value = 0 }
local GK_Excl = { at = 0, char = nil, list = {} }

local function GKFlat(v)
    return Vector3.new(v.X, 0, v.Z)
end

local function GKNum(n)
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end

local function GKVec(v)
    return typeof(v) == "Vector3" and GKNum(v.X) and GKNum(v.Y) and GKNum(v.Z)
end

local function GKUnit(v, fallback)
    v = GKFlat(v)
    if v.Magnitude > GKCfg.tiny then return v.Unit end
    return fallback or Vector3.new(0, 0, -1)
end

local function GKLoad()
    if GK.Loaded then return true end
    local paths = {
        Dive = "Modules.Actions.GoalkeeperDive",
        Assist = "Modules.Actions.GoalkeeperDiveAssist",
        Actions = "Modules.Actions.ActionCommands",
        Protocol = "Modules.Actions.ActionRemoteProtocol",
        Locks = "Modules.Actions.ActionLocks",
        Contacts = "Modules.Actions.GoalkeeperActions",
        Physics = "Modules.Ball.Physics",
        Hitboxes = "Modules.Gameplay.HitboxSettings",
        Prediction = "Modules.Gameplay.GoalkeeperPrediction",
        Match = "Modules.Gameplay.MatchSettings",
        Controllers = "Modules.Characters.CharacterControllers",
        Grounding = "Modules.Characters.Grounding",
        Ragdoll = "Modules.Characters.Ragdoll",
        Renderer = "Client.Gameplay.Ball.Renderer",
        Teams = "Client.Gameplay.ActorTeams",
        Practice = "Client.Gameplay.PracticeSession",
        Movement = "Client.Gameplay.Player.Movement",
        Presentation = "Client.Gameplay.Actions.GoalkeeperDivePresentation",
        Slide = "Client.Gameplay.Actions.SlideTackleInput",
        Dodge = "Client.Gameplay.Actions.Dodge",
        Freeze = "Client.Gameplay.KickoffFreeze",
        Replay = "Client.Gameplay.Replay.GoalReplay",
        Clock = "Client.Player.CharacterMotionSmoothing",
        Role = "Client.Gameplay.Player.GoalkeeperRole",
        Actors = "Modules.Characters.Actors",
        Motion = "Modules.Characters.CharacterMotion",
    }
    for name, path in pairs(paths) do
        local m = IS_LoadModule(path)
        if not m then
            GK.Detail = "Missing module: " .. path
            return false
        end
        GKM[name] = m
    end
    -- The positioning constants describe the keeper area on this game build.
    local okPosition, positioning = pcall(IS_LoadModule, "Modules.Gameplay.GoalkeeperPositioning")
    if okPosition then GKM.Positioning = positioning end
    GK.Loaded = true
    return true
end

local function GKGoalHalfWidth(context)
    local goal = context.goal
    local frame, size, axis = goal.CFrame, goal.Size, context.right
    return math.max(GKCfg.half, (
        math.abs(frame.RightVector:Dot(axis)) * size.X
        + math.abs(frame.UpVector:Dot(axis)) * size.Y
        + math.abs(frame.LookVector:Dot(axis)) * size.Z
    ) * GKCfg.half)
end

local function GKOpeningContains(context,point,radius)
    if not context or not context.goal or not GKVec(point) then return false end
    local goal=context.goal
    local frame,size=goal.CFrame,goal.Size
    local extentY=(math.abs(frame.RightVector.Y)*size.X+math.abs(frame.UpVector.Y)*size.Y
        +math.abs(frame.LookVector.Y)*size.Z)*0.5
    local r=GKNum(radius) and math.max(0,radius) or 0
    local inset=math.min(0.4,r*0.25)
    local side=(point-goal.Position):Dot(context.right)
    local height=point.Y-goal.Position.Y
    return math.abs(side)<=math.max(0,GKGoalHalfWidth(context)-inset)
        and height<=extentY-inset and height>=-extentY-r
end

local function GKBarricadeDepth(context)
    local now = os.clock()
    if GK_SafeDepth.goal == context.goal and now - GK_SafeDepth.at < IS_Tune.SafeDepthRefresh then
        return GK_SafeDepth.value
    end
    GK_SafeDepth.at = now
    GK_SafeDepth.goal = context.goal
    GK_SafeDepth.value = 0
    local parts = IS_BarricadeParts()
    if #parts == 0 then return 0 end
    GK_BarrierRP.FilterDescendantsInstances = parts
    local width = GKGoalHalfWidth(context)
    local forward = context.forward
    local best = 0
    for _, offset in ipairs({ 0, width * 0.5, -width * 0.5, width * 0.9, -width * 0.9 }) do
        local origin = context.goal.Position + context.right * offset + Vector3.new(0, 1.5, 0)
        local hit = IS_Workspace:Raycast(origin, forward * GKCfg.boxDepth, GK_BarrierRP)
        if hit then
            local thickness = 0
            local part = hit.Instance
            if part and part:IsA("BasePart") then
                local cf, size = part.CFrame, part.Size
                thickness = math.abs(cf.RightVector:Dot(forward)) * size.X
                    + math.abs(cf.UpVector:Dot(forward)) * size.Y
                    + math.abs(cf.LookVector:Dot(forward)) * size.Z
            end
            local clear = hit.Distance + thickness + IS_Tune.SafeDepthMargin
            if clear > best then best = clear end
        end
    end
    GK_SafeDepth.value = best
    return best
end

local function GKInputActive()
    if IS_UserInput:GetFocusedTextBox() then return true end
    for _, key in ipairs({ Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D }) do
        if IS_UserInput:IsKeyDown(key) then return true end
    end
    return false
end

local function GKWriteMove(char, vector)
    if GKS.constrainMove then vector = GKS.constrainMove(char, vector) end
    local ok = pcall(GKM.Controllers.SetMoveCommand, char, vector)
    if not ok then return false end
    GKS.moveOwned = vector
    GKS.moveChar = char
    return true
end

local function GKStopMove()
    local char, owned = GKS.moveChar, GKS.moveOwned
    GKS.moveOwned, GKS.moveChar = nil, nil
    GKS.posActive = false
    GKS.posTarget = nil
    GKS.posKey = nil
    if not owned or owned.Magnitude == 0 then return end
    if not char or not char.Parent then return end
    if GKInputActive() then return end
    local ok, current = pcall(GKM.Controllers.GetMoveCommand, char)
    if not ok or not GKVec(current) then return end
    if current.Magnitude == 0 then return end
    if current.Unit:Dot(owned.Unit) <= GKCfg.stopDotThreshold then return end
    pcall(GKM.Controllers.SetMoveCommand, char, Vector3.zero)
end

local function GKFinishMotion(cancel)
    if GKS.controller and cancel then pcall(GKS.controller.Cancel) end
    GKS.controller = nil
    if GKS.lockHeld and GKS.lockName then
        pcall(GKM.Movement.UnlockMovement, GKS.lockName)
        GKS.lockHeld = false
    end
end

local function GKReleaseJump()
    if GKS.jump then
        pcall(GKM.Movement.ReleaseJump)
        GKS.jump = nil
    end
end

local function GKReleaseAll()
    GKStopMove()
    GKReleaseJump()
    GKFinishMotion(true)
    GKS.lastFrame = nil
    GKS.lastPosFrame = nil
    GKS.pending = nil
    GKS.wasKeeper = false
    GKS.miniRushReturnUntil = nil
    GKS.rushKey = nil
    GKS.coverFrame = nil
    GKS.ballSignature = nil
    GKS.allowPositioning = false
    GKS.pushUntil = 0
    GKS.pushSide = nil
    GKS.detourSide = nil
    GKS.detourUntil = 0
    GKS.stuckPos = nil
end

local function GKBlocked(char, root)
    local okSuspended, suspended = pcall(GKM.Controllers.IsSuspended, char)
    if okSuspended and suspended then return "SUSPENDED" end
    local ragdolled
    if type(GKM.Ragdoll.IsLocallyRagdolled) == "function" then
        local ok, value = pcall(GKM.Ragdoll.IsLocallyRagdolled, IS_LocalPlayer)
        ragdolled = ok and value
    elseif type(GKM.Ragdoll.IsEnabled) == "function" then
        local ok, value = pcall(GKM.Ragdoll.IsEnabled, char)
        ragdolled = ok and value
    end
    if ragdolled then return "RAGDOLL" end
    local okFreeze, frozen = pcall(GKM.Freeze.IsFrozen)
    local okReplay, replay = pcall(GKM.Replay.IsActive)
    if (okFreeze and frozen) or (okReplay and replay) then return "ROUND TRANSITION" end
    local okSlide, sliding = pcall(GKM.Slide.IsSlideTackling)
    if okSlide and sliding then return "MANUAL SLIDE" end
    local okDodge, dribbling = pcall(GKM.Dodge.IsDribbling)
    if okDodge and dribbling then return "MANUAL DODGE" end
    local okDive, diving = pcall(GKM.Dive.IsDiveConstraintActive, root)
    if okDive and diving then return "DIVE IN PROGRESS" end
    local okVolley, volleyUser = pcall(GKM.Renderer.GetVolleyLockUserId)
    local okLock, locked = pcall(GKM.Locks.HasGoalkeeperDiveBlock, IS_LocalPlayer, okVolley and volleyUser or nil)
    if okLock and locked then return "ACTION LOCK" end
    local okSources, sources = pcall(GKM.Movement.GetZeroWalkSpeedSources)
    if okSources and type(sources) == "table" and #sources > 0 then return "MOVEMENT LOCK" end
    return nil
end

local function GKContext(root, state)
    local okPractice, practiceGoal = pcall(GKM.Practice.GetDefendedGoalPart)
    if not okPractice then practiceGoal = nil end
    local goal = practiceGoal
    local mode, team, attack = "PRACTICE", nil, nil
    if not goal then
        mode = "MATCH"
        local okTeam, name = pcall(GKM.Teams.GetActorTeamName, IS_LocalPlayer)
        team = okTeam and name or nil
        if not team then return nil end
        local map = IS_Workspace:FindFirstChild("Map")
        local data = map and map:FindFirstChild("Data")
        local home = data and data:FindFirstChild(team)
        local okOpp, opponentName = pcall(GKM.Match.GetOpposingTeamName, team)
        local opponent = data and okOpp and opponentName and data:FindFirstChild(opponentName)
        goal = home and home:FindFirstChild("Goal")
        attack = opponent and opponent:FindFirstChild("Goal")
    end
    if not (goal and goal:IsA("BasePart")) then return nil end
    local forward
    if attack and attack:IsA("BasePart") then
        forward = GKUnit(attack.Position - goal.Position)
    else
        local axis = goal.Size.X < goal.Size.Z * GKCfg.half and goal.CFrame.RightVector or goal.CFrame.LookVector
        forward = GKUnit(axis)
        local reference = root.Position - goal.Position
        if math.abs(GKFlat(reference):Dot(forward)) < 0.3 and state and state.Position then
            reference = state.Position - goal.Position
        end
        if reference:Dot(forward) < 0 then forward = -forward end
    end
    return {
        goal = goal, team = team, mode = mode,
        forward = forward, right = Vector3.new(-forward.Z, 0, forward.X),
    }
end

-- Keep automated keeper movement inside conservative bounds of the role area.
GKS.zoneBounds=function(margin)
 local c=GKM.Positioning and GKM.Positioning.Constants or {}
 local depth=tonumber(c.GoalkeeperAreaDepth) or 28
 local halfWidth=tonumber(c.GoalHalfWidth) or 21
 return 2.5,math.max(4,depth-margin),math.max(5,halfWidth-margin)
end
GKS.zoneContains=function(context,position,margin)
 if not context or not context.goal then return false end
 local low,high,width=GKS.zoneBounds(margin)
 local offset=position-context.goal.Position
 local depth=offset:Dot(context.forward)
 local side=offset:Dot(context.right)
 return depth>=low and depth<=high and math.abs(side)<=width
end
GKS.clampZonePoint=function(context,position,margin)
 local low,high,width=GKS.zoneBounds(margin)
 local offset=position-context.goal.Position
 local depth=math.clamp(offset:Dot(context.forward),low,high)
 local side=math.clamp(offset:Dot(context.right),-width,width)
 local point=context.goal.Position+context.forward*depth+context.right*side
 return Vector3.new(point.X,position.Y,point.Z)
end
GKS.constrainMove=function(character,vector)
 local root=IS_Root(character)
 if not root or typeof(vector)~="Vector3" then return Vector3.zero end
 local context=GKContext(root,nil)
 if not context then return Vector3.zero end
 local low,high,width=GKS.zoneBounds(4)
 local offset=root.Position-context.goal.Position
 local depth=offset:Dot(context.forward)
 local side=offset:Dot(context.right)
 local forward=vector:Dot(context.forward)
 local lateral=vector:Dot(context.right)
 local probe=5
 forward=(math.clamp(depth+forward*probe,low,high)-depth)/probe
 lateral=(math.clamp(side+lateral*probe,-width,width)-side)/probe
 local result=context.forward*forward+context.right*lateral
 if result.Magnitude>1 then result=result.Unit end
 return result
end

-- Return to the middle of the defended goal without walking behind its line.
GKS.moveHome=function(character,root)
 if not root or GKInputActive() then return false end
 local context=GKContext(root,nil)
 if not context then return false end
 local destination=context.goal.Position+context.forward*GKCfg.homeDepth
 destination=GKS.clampZonePoint(context,destination,4)
 local direction=GKFlat(destination-root.Position)
 if direction.Magnitude<=0.8 then GKStopMove();return true end
 return GKWriteMove(character,direction.Unit)
end

local function GKExclusions(char)
    local now = os.clock()
    if GK_Excl.char == char and now - GK_Excl.at < IS_Tune.ExclusionRefresh then
        return GK_Excl.list
    end
    local list = { char }
    local okBall, ball = pcall(GKM.Renderer.GetBall)
    if okBall and ball then list[#list + 1] = ball end
    GK_Excl.char = char
    GK_Excl.at = now
    GK_Excl.list = list
    return list
end

local function GKHitBlocks(hit)
    if not hit then return false end
    local model = hit.Instance:FindFirstAncestorOfClass("Model")
    if model and model:FindFirstChildOfClass("Humanoid") then return false end
    return true
end

local function GKPathFree(origin, delta, exclusions)
    GK_RP.FilterDescendantsInstances = exclusions
    return not GKHitBlocks(IS_Workspace:Raycast(origin, delta, GK_RP))
end

local function GKDetourSide(root, context, exclusions)
    local length = IS_Tune.ObstacleRange * 2
    local step = GKCfg.detourStep
    local candidates = {
        context.right, -context.right, context.forward, -context.forward,
        GKUnit(context.forward + context.right, context.forward),
        GKUnit(context.forward - context.right, context.forward),
        GKUnit(-context.forward + context.right, -context.forward),
        GKUnit(-context.forward - context.right, -context.forward),
    }
    local best, bestFree = nil, 0
    for _, side in ipairs(candidates) do
        local free = 0
        local origin = root.Position
        while free < length do
            local advance = math.min(step, length - free)
            local clear = true
            for _, lift in ipairs({ 0, 1.2 }) do
                if not GKPathFree(origin + Vector3.new(0, lift, 0), side * advance, exclusions) then
                    clear = false
                    break
                end
            end
            if not clear then break end
            origin = origin + side * advance
            free = free + advance
        end
        if free >= length then return side end
        if free > bestFree then best, bestFree = side, free end
    end
    if best and bestFree >= GKCfg.detourMinFree then return best end
    return nil
end

local function GKClampTarget(root, target, exclusions)
    local origin = root.Position
    local flat = GKFlat(target - origin)
    local dist = flat.Magnitude
    if dist < 0.5 then return target end
    local dir = flat.Unit
    GK_RP.FilterDescendantsInstances = exclusions
    local hit = IS_Workspace:Raycast(origin, dir * dist, GK_RP)
    if GKHitBlocks(hit) then
        local stop = math.max(0, hit.Distance - IS_Tune.TargetStandoff)
        return origin + dir * stop
    end
    return target
end

local function GKTrajectory(state)
    if not state or not GKVec(state.Position) or not GKVec(state.Velocity) then return nil end
    return {
        sequence = GKNum(state.MovementSequence) and state.MovementSequence or nil,
        actionId = GKNum(state.ActionId) and state.ActionId or nil,
        flight = GKNum(state.FlightStartedAt) and state.FlightStartedAt or nil,
        radius = GKNum(state.Radius) and state.Radius or nil,
        blocked = state.BlockedGoalTeamName,
    }
end

local function GKSameTrajectory(a, b)
    if a == b then return true end
    if not a or not b then return true end
    return a.sequence == b.sequence and a.actionId == b.actionId
        and a.flight == b.flight and a.radius == b.radius and a.blocked == b.blocked
end

local function GKNoteReplan()
    GKS.lastFrame = nil
    GKS.nextPlanAt = 0
end

local function GKOwnCrossing(state, world, context, timestamp)
    local goal = context.goal.Position
    local forward, right = context.forward, context.right
    local maxTime = math.min(GKM.Prediction.Constants.GoalCrossingMaximumPredictionSeconds, GKCfg.ownCrossingHorizon)
    local width = GKGoalHalfWidth(context) + GKCfg.approachMargin
    local scratch = {}
    local previous = state.Position
    local previousDepth = (previous - goal):Dot(forward)
    local t = 0
    while t < maxTime - GKCfg.tinyTime do
        local nextTime = math.min(maxTime, t + GKCfg.ownCrossingStep)
        if nextTime <= t then break end
        local ok, nxt = pcall(GKM.Physics.GetStateAtTime, state, timestamp + nextTime, world, scratch)
        if not ok or type(nxt) ~= "table" or not GKVec(nxt.Position) then break end
        local point = nxt.Position
        local depth = (point - goal):Dot(forward)
        if previousDepth > 0 and depth <= 0 then
            local span = previousDepth - depth
            local alpha = span > GKCfg.tiny and previousDepth / span or 0
            local crossing = previous:Lerp(point, alpha)
            return crossing, timestamp + nextTime - (nextTime - t) * (1 - alpha)
        end
        if nxt.Mode == "Resting" then break end
        previous = point
        previousDepth = depth
        t = nextTime
    end
    return nil
end

local function GKMatchOwner()
    local ok, owner = pcall(GKM.Renderer.GetOwnedUserId)
    if not ok then return false, nil end
    if type(GKM.Renderer.GetMatchBallId)=="function" and type(GKM.Renderer.GetMainMatchOwnerUserId)=="function" then
        local gotId,id=pcall(GKM.Renderer.GetMatchBallId)
        if gotId and id~=nil and id~=0 then
            local gotMain,main=pcall(GKM.Renderer.GetMainMatchOwnerUserId)
            if gotMain and (main==nil or type(main)=="number") then owner=main end
        end
    end
    if owner==0 then owner=nil end
    return true,owner
end

local function GKMatchBallPosition()
    local hasMatch=false
    if type(GKM.Renderer.GetMatchBallId)=="function" then
        local ok,id=pcall(GKM.Renderer.GetMatchBallId)
        hasMatch=ok and id~=nil and id~=0
    end
    if hasMatch and type(GKM.Renderer.GetMainMatchPosition)=="function" then
        local ok,position=pcall(GKM.Renderer.GetMainMatchPosition)
        if ok and GKVec(position) then return true,position end
    end
    local ok,position=pcall(GKM.Renderer.GetPosition)
    return ok and GKVec(position),position
end

local function GKMatchMovementState()
    if type(GKM.Renderer.GetMatchBallId)=="function" and type(GKM.Renderer.GetAuthoritativeMovementStateById)=="function" then
        local ok,id=pcall(GKM.Renderer.GetMatchBallId)
        if ok and id~=nil and id~=0 then
            local got,state,world=pcall(GKM.Renderer.GetAuthoritativeMovementStateById,id)
            if got and type(state)=="table" and not world and type(GKM.Renderer.GetMatchBoundaryWorld)=="function" then
                local gotWorld,matchWorld=pcall(GKM.Renderer.GetMatchBoundaryWorld)
                if gotWorld then world=matchWorld end
            end
            if got and type(state)=="table" and GKVec(state.Position) and GKVec(state.Velocity) and world then
                return true,state,world
            end
        end
    end
    return pcall(GKM.Renderer.GetAuthoritativeMovementState)
end

local function GKPassIntercept(state,root,context,age)
    if not GKVec(state.Position) or not GKVec(state.Velocity) or not GKNum(age) or age<0 or age>1.2 then return nil end
    local delta=GKFlat(state.Position-root.Position)
    local velocity=GKFlat(state.Velocity)
    local speed2=velocity:Dot(velocity)
    local depth=(state.Position-context.goal.Position):Dot(context.forward)
    if speed2<100 or delta.Magnitude>32 or depth<0 or depth>GKCfg.boxDepth+3 then return nil end
    if state.Position.Y-root.Position.Y>14 or state.Position.Y-root.Position.Y< -4 then return nil end
    local arrival=-delta:Dot(velocity)/speed2
    if arrival<0.03 or arrival>0.95 then return nil end
    local closest=delta+velocity*arrival
    if closest.Magnitude>12 then return nil end
    return math.min(1.20,arrival+0.22),state.Position+state.Velocity*arrival
end

local function GKSnapshot(char, root, hum)
    local readClock = os.clock()
    local okOwner, owner = GKMatchOwner()
    if not okOwner or owner ~= nil then return nil end
    local okState, state, world = GKMatchMovementState()
    if not okState or not state or not world then return nil end
    if not GKVec(state.Position) or not GKVec(state.Velocity) then return nil end
    local sourceTrajectory = GKTrajectory(state)
    local context = GKContext(root, state)
    if not context then return nil end
    local okClock, timestamp = pcall(GKM.Clock.GetSmoothedServerTime)
    if not okClock or not GKNum(timestamp) then return nil end
    if GKNum(state.UpdatedAt) then
        if state.UpdatedAt > timestamp + GKCfg.stateFutureTolerance then return nil end
        timestamp = math.max(timestamp, state.UpdatedAt)
    end
    local okCurrent, current = pcall(GKM.Physics.GetStateAtTime, state, timestamp, world, {})
    if not okCurrent or type(current) ~= "table" or not GKVec(current.Position) then return nil end
    local radius = current.Radius or GKM.Physics.BallRadius
    if not GKNum(radius) or radius <= 0 then return nil end

    local position, crossingTime
    local bouncedBeforePlane=false
    local ownGoalsOff = false
    if context.team and state.BlockedGoalTeamName == context.team
        and type(GKM.Match.AreOwnGoalsEnabled) == "function" then
        local okOwn, enabled = pcall(GKM.Match.AreOwnGoalsEnabled)
        ownGoalsOff = okOwn and enabled == false
    end
    if not ownGoalsOff then
        local okCross, p, t = pcall(GKM.Prediction.GetGoalCrossing, current, world, context.goal,
            timestamp, GKM.Prediction.Constants.GoalCrossingMaximumPredictionSeconds)
        if okCross then
            position, crossingTime = p, t
        end
    end
    if position ~= nil and (not GKVec(position) or not GKNum(crossingTime)) then return nil end

    local ballDepth = (current.Position - context.goal.Position):Dot(context.forward)
    if not ownGoalsOff and ballDepth > 0 and ballDepth <= GKCfg.ownCrossingPreferDepth then
        local ownPosition, ownTime = GKOwnCrossing(current, world, context, timestamp)
        if ownPosition then
            local ownEta = ownTime - timestamp
            local gameEta = (position and GKNum(crossingTime)) and (crossingTime - timestamp) or nil
            if not position
                or (gameEta and ownEta <= GKCfg.diveWindow and ownEta < gameEta - GKCfg.ownCrossingLead) then
                position, crossingTime = ownPosition, ownTime
            end
        end
    end

    if position == nil and not ownGoalsOff then
        local depth = (current.Position - context.goal.Position):Dot(context.forward)
        local approach = current.Velocity:Dot(context.forward)
        if depth > GKCfg.half and depth <= GKCfg.approachMaxDepth and approach < -GKCfg.approachSpeed then
            local eta = depth / -approach
            local lateral = (current.Position - context.goal.Position):Dot(context.right)
                + (current.Velocity - context.forward * approach):Dot(context.right) * eta
            local width = GKGoalHalfWidth(context) + GKCfg.approachMargin
            if eta <= GKCfg.diveWindow and math.abs(lateral) <= width then
                position = current.Position + GKFlat(current.Velocity) * eta
                local gotFuture,future=pcall(GKM.Physics.GetStateAtTime,current,timestamp+eta,world,{})
                if gotFuture and type(future)=="table" and GKVec(future.Position) then
                    local futureDepth=(future.Position-context.goal.Position):Dot(context.forward)
                    if math.abs(futureDepth)<=math.max(2,radius*2) then
                        position=future.Position
                    elseif futureDepth>math.max(2,radius*2) and (future.Mode=="Resting"
                        or (GKVec(future.Velocity) and future.Velocity:Dot(context.forward)>1)) then
                        position=nil
                        bouncedBeforePlane=true
                    end
                end
                crossingTime = position and timestamp + eta or nil
            end
        end
    end

    local wallShot=bouncedBeforePlane
    if position and not GKOpeningContains(context,position,radius) then
        wallShot=true
        position,crossingTime=nil,nil
    end
    -- If the game predictor returns no crossing, check the physically sampled
    -- goal-plane position so an obvious wide/high wall shot is not mistaken
    -- for a nearby pass.
    if not position and not wallShot and not ownGoalsOff and GKVec(current.Velocity) then
        local depth=(current.Position-context.goal.Position):Dot(context.forward)
        local along=current.Velocity:Dot(context.forward)
        if depth>0 and along< -GKCfg.approachSpeed then
            local eta=depth/-along
            if eta>0 and eta<=GKCfg.diveWindow then
                local ok,future=pcall(GKM.Physics.GetStateAtTime,current,timestamp+eta,world,{})
                if ok and type(future)=="table" and GKVec(future.Position) then
                    local futureDepth=(future.Position-context.goal.Position):Dot(context.forward)
                    if math.abs(futureDepth)<=math.max(2,radius*2)
                        and not GKOpeningContains(context,future.Position,radius) then wallShot=true end
                end
            end
        end
    end
    local passIntercept=false
    if not position and not wallShot and GKS.lastOppCarrierAt then
        local passEta,passPoint=GKPassIntercept(current,root,context,os.clock()-GKS.lastOppCarrierAt)
        if passEta then position,crossingTime=passPoint,timestamp+passEta;passIntercept=true end
    end
    local okFloor, floorY = pcall(GKM.Grounding.GetStandingY, hum, root)
    if not okFloor or not GKNum(floorY) then floorY = root.Position.Y end
    local jumpSpeed = hum.UseJumpPower and hum.JumpPower
        or math.sqrt(math.max(0, 2 * IS_Workspace.Gravity * hum.JumpHeight))
    if not GKNum(jumpSpeed) then jumpSpeed = 0 end
    local okStateH, humState = pcall(GKM.Controllers.GetHumanoidState, char, hum)
    local okLanded, landed = pcall(GKM.Controllers.IsLanded, char, hum)
    local okVel, locomotion = pcall(GKM.Controllers.GetLocomotionVelocity, char, hum)
    local movementVelocity = okVel and GKVec(locomotion) and GKFlat(locomotion) or Vector3.zero
    local okBall, ballId = pcall(GKM.Renderer.GetMatchBallId)

    return {
        character = char, root = root, humanoid = hum,
        rootCF = root.CFrame, velocity = root.AssemblyLinearVelocity,
        movementVelocity = movementVelocity,
        floorY = floorY, landed = okLanded and landed == true,
        airborne = okStateH and (humState == Enum.HumanoidStateType.Jumping or humState == Enum.HumanoidStateType.Freefall),
        jumpSpeed = jumpSpeed, gravity = IS_Workspace.Gravity,
        state = current, world = world, at = timestamp, readClock = readClock,
        sourceTrajectory = sourceTrajectory,
        context = context, radius = radius,
        ballId = okBall and ballId or nil,
        flightKey = tostring(okBall and ballId) .. ":" .. tostring(state.ActionId or state.StartedAt),
        goalPosition = position, goalTime = crossingTime, passIntercept=passIntercept, wallShot=wallShot,
        eta = position and GKNum(crossingTime) and (crossingTime - timestamp) or nil,
    }
end

local function GKPlannerDeadline(f, plan)
    local anchor = f.plannerAnchor or f.readClock
    local hz = GKNum(f.eta) and f.eta <= GKCfg.urgentWindow and GKCfg.urgentRate or GKCfg.planRate
    local deadline = anchor + 1 / hz
    if plan and plan.kind == "DIVE" and GKNum(plan.delay) and plan.delay > 0 then
        deadline = math.min(deadline, f.readClock + plan.delay)
    end
    return deadline
end

local function GKSampleFlight(f, horizon)
    local points = { { t = 0, p = f.state.Position } }
    if not GKNum(horizon) or horizon <= 0 then return points end
    local step = GKCfg.sampleStep
    if f.eta and f.eta <= GKCfg.urgentWindow then step = math.min(step, GKCfg.urgentSampleStep) end
    local a, b, state = {}, {}, f.state
    local settled = false
    local t = 0
    while t < horizon - GKCfg.tinyTime do
        t = math.min(horizon, t + step)
        if not settled then
            local out = state == a and b or a
            local ok, next = pcall(GKM.Physics.GetStateAtTime, state, f.at + t, f.world, out)
            if not ok or type(next) ~= "table" or not GKVec(next.Position) then break end
            state = next
            if state.Mode == "Resting" and type(GKM.Physics.IsStateSettled) == "function" then
                local okSettled, value = pcall(GKM.Physics.IsStateSettled, state, f.world)
                settled = okSettled and value == true
            end
        end
        points[#points + 1] = { t = t, p = state.Position }
    end
    return points
end

local function GKLandingTime(f)
    if not f.airborne then return 0 end
    local height = math.max(0, f.rootCF.Position.Y - f.floorY)
    local velocity = f.velocity.Y
    if f.gravity > 0 then
        local speed = math.sqrt(velocity * velocity + 2 * f.gravity * height)
        if velocity < 0 then
            return 2 * height / math.max(speed - velocity, GKCfg.landingEpsilon)
        end
        return (velocity + speed) / f.gravity
    end
    return velocity < 0 and height / -velocity or math.huge
end

local function GKNaturalRoot(f, t)
    local dy = 0
    if not f.landed then
        dy = math.max(f.floorY - f.rootCF.Position.Y, f.velocity.Y * t - GKCfg.half * f.gravity * t * t)
    end
    return f.rootCF + f.movementVelocity * t + Vector3.new(0, dy, 0)
end

local function GKJumpedRoot(f, t, queueDelay)
    local elapsed = math.max(0, t - queueDelay)
    local rise = math.max(0, f.jumpSpeed * elapsed - GKCfg.half * f.gravity * elapsed * elapsed)
    return f.rootCF + f.movementVelocity * t + Vector3.new(0, rise, 0)
end

local function GKDiveRoot(f, plan, t)
    local elapsed = math.max(0, t - plan.delay)
    local assist = plan.assist
    local distance = GKM.Dive.Constants.Distance + (assist and assist.ExtraDistance or 0)
    local scale = assist and assist.TravelScale or 1
    local vertical = assist and assist.InitialVerticalVelocity or GKM.Dive.Constants.InitialVerticalVelocity
    local gravity = assist and assist.Gravity or GKM.Dive.Constants.GravityStudsPerSecondSquared
    local direction = plan.direction
    if assist and assist.YawRadians ~= 0 then
        direction = GKM.Dive.RotateFlatDirection(direction, assist.YawRadians)
    end
    local okTravel, travel = pcall(GKM.Dive.GetTravel, elapsed * scale, distance)
    if not okTravel or not GKNum(travel) then travel = 0 end
    local rise = math.max(f.floorY - plan.origin.Position.Y, vertical * elapsed + GKCfg.half * gravity * elapsed * elapsed)
    return plan.origin + direction * travel + Vector3.new(0, rise, 0)
end

local function GKRootAt(f, plan, t)
    if plan.kind == "HOLD" then return GKNaturalRoot(f, t) end
    if plan.kind == "JUMP" then return GKJumpedRoot(f, t, plan.queueDelay) end
    return GKDiveRoot(f, plan, t)
end

local function GKPaddedBox(source, amount)
    return {
        Size = source.Size + Vector3.new(amount, amount, amount),
        CFrameOffset = source.CFrameOffset,
        Shape = source.Shape,
    }
end

local function GKReceiveBox(f, plan, airborne)
    if plan.kind == "HOLD" then
        local source = airborne and GKM.Hitboxes.AirReceive or GKM.Hitboxes.Receive
        local ok, box = pcall(GKM.Hitboxes.ExtendToFeet, source, f.humanoid, f.root)
        if ok and type(box) == "table" then return box end
        return source
    end
    if plan.kind == "JUMP" then
        return GKPaddedBox(GKM.Hitboxes.AirReceive, f.radius * 2)
    end
    local padding = math.max(GKM.Contacts.Constants.ContactPadding or GKCfg.contactPaddingFloor, f.radius * 2)
    return GKPaddedBox(GKM.Hitboxes.AirReceive, padding)
end

local function GKDiveBounds(f, plan)
    local box = GKM.Hitboxes.AirReceive
    local padding = GKM.Contacts.Constants.ContactPadding or GKCfg.contactPaddingFloor
    if not box or not GKVec(box.Size) or box.Size.X <= 0 or box.Size.Y <= 0 or box.Size.Z <= 0
        or typeof(box.CFrameOffset) ~= "CFrame" or not GKVec(box.CFrameOffset.Position)
        or typeof(plan.origin) ~= "CFrame" or not GKVec(plan.origin.Position)
        or not GKNum(f.radius) or f.radius <= 0 then
        return nil, nil
    end
    padding = math.max(GKCfg.contactPaddingFloor, padding, f.radius * 2)
    local half = (box.Size + Vector3.new(padding, padding, padding)) * GKCfg.half
    local basis = plan.origin * box.CFrameOffset
    local right, up, look = basis.RightVector, basis.UpVector, basis.LookVector
    local offset = plan.origin:VectorToWorldSpace(box.CFrameOffset.Position)
    if not GKVec(right) or not GKVec(up) or not GKVec(look) or not GKVec(offset) then
        return nil, nil
    end
    local p = plan.origin.Position
    local margin = GKCfg.boundsMargin + math.max(math.abs(p.X), math.abs(p.Y), math.abs(p.Z)) * GKCfg.boundsCoordScale
    local extent = Vector3.new(
        math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z + margin,
        math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(look.Y) * half.Z + margin,
        math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z + margin)
    if not GKVec(extent) then return nil, nil end
    return offset, extent
end

local function GKInspect(f, plan, points, requireContact)
    local isDive = plan.kind == "DIVE" or plan.kind == "JUMP_DIVE"
    local first = isDive and plan.delay or (plan.kind == "JUMP" and plan.queueDelay + GKCfg.sampleStep or 0)
    local last = math.min(f.eta - GKCfg.goalBuffer,
        isDive and (plan.delay + GKM.Dive.Constants.HitboxCurveSeconds) or GKCfg.diveWindow)
    if plan.kind == "JUMP" and f.gravity > 0 and f.jumpSpeed > 0 then
        last = math.min(last, plan.queueDelay + 2 * f.jumpSpeed / f.gravity)
    end
    if last <= first then return nil end

    local landingAt = plan.kind == "HOLD" and GKLandingTime(f) or 0
    local airBox = landingAt > 0 and GKReceiveBox(f, plan, true) or nil
    local groundBox = GKReceiveBox(f, plan, false)
    local contact, nearest, deepest = nil, math.huge, 0
    local prevRoot, prevTime
    local options = isDive and { BallRadius = f.radius } or nil
    local boundOffset, boundExtent
    if isDive then
        boundOffset, boundExtent = GKDiveBounds(f, plan)
    end

    for i = 2, #points do
        local left, right = points[i - 1], points[i]
        if right.t > first and left.t < last then
            local t0 = math.max(first, left.t)
            local stop = math.min(last, right.t)
            while t0 < stop do
                local airborne = airBox ~= nil and t0 < landingAt
                local t1 = airborne and math.min(stop, landingAt) or stop
                local box = airborne and airBox or groundBox
                local width = right.t - left.t
                local p0 = left.p:Lerp(right.p, (t0 - left.t) / width)
                local p1 = left.p:Lerp(right.p, (t1 - left.t) / width)
                local r0 = prevTime == t0 and prevRoot or GKRootAt(f, plan, t0)
                local r1 = GKRootAt(f, plan, t1)
                prevRoot, prevTime = r1, t1

                local relativeHeight = p1.Y - r1.Position.Y
                local relativeEnd
                local measureMiss = true
                if boundExtent and boundOffset then
                    relativeEnd = p1 - r1.Position - boundOffset
                    local dx = math.max(math.abs(relativeEnd.X) - boundExtent.X, 0)
                    local dy = math.max(math.abs(relativeEnd.Y) - boundExtent.Y, 0)
                    local dz = math.max(math.abs(relativeEnd.Z) - boundExtent.Z, 0)
                    local threshold = math.max(nearest, GKCfg.tiny)
                    measureMiss = not (dx * dx + dy * dy + dz * dz > threshold * threshold)
                end

                if measureMiss and (not isDive or relativeHeight <= GKM.Dive.Constants.MaximumSaveHeight) then
                    local okMiss, miss, localPoint = pcall(GKM.Hitboxes.GetMissVector, r1 * box.CFrameOffset, box, p1)
                    if okMiss and GKVec(miss) then
                        nearest = math.min(nearest, miss.Magnitude)
                        if miss.Magnitude < GKCfg.tiny and GKVec(localPoint) then
                            local h = box.Size * GKCfg.half
                            local radial = math.sqrt((localPoint.X / h.X) ^ 2 + (localPoint.Z / h.Z) ^ 2)
                            deepest = math.max(deepest, 1 - math.max(radial, math.abs(localPoint.Y / h.Y)))
                        end
                    end
                end

                local alpha
                if isDive then
                    local possible = not contact or t0 < contact
                    if possible and boundExtent and boundOffset and relativeEnd then
                        local a = p0 - r0.Position - boundOffset
                        local b, h = relativeEnd, boundExtent
                        possible = not (
                            (a.X > h.X and b.X > h.X) or (a.X < -h.X and b.X < -h.X)
                            or (a.Y > h.Y and b.Y > h.Y) or (a.Y < -h.Y and b.Y < -h.Y)
                            or (a.Z > h.Z and b.Z > h.Z) or (a.Z < -h.Z and b.Z < -h.Z))
                    end
                    if possible and options then
                        options.StartRootCFrame = r0
                        options.EndRootCFrame = r1
                        local okHit, hit = pcall(GKM.Contacts.FindDiveSaveContact, IS_LocalPlayer, p0, p1, options)
                        if okHit and type(hit) == "table" then alpha = hit.Alpha end
                    end
                else
                    local okAlpha, value = pcall(GKM.Hitboxes.GetSegmentEnterAlpha,
                        { CFrame = r1 }, box, p0 + r1.Position - r0.Position, p1)
                    if okAlpha then alpha = value end
                end
                if GKNum(alpha) and alpha >= 0 and alpha <= 1 then
                    local time = t0 + (t1 - t0) * alpha
                    if (not airborne or time < landingAt)
                        and time < f.eta - GKCfg.goalBuffer - GKCfg.tinyTime then
                        contact = contact and math.min(contact, time) or time
                        nearest = 0
                    end
                end
                t0 = t1
            end
        end
        if right.t >= last then break end
    end
    if requireContact and not contact then return nil end
    if nearest == math.huge then return nil end
    return { time = contact, miss = nearest, clearance = math.max(0, deepest) }
end

local function GKDirections(f)
    local filter = GKCfg.diveFilter
    local result
    if filter == "front" then
        result = { "forward" }
    elseif filter == "leftOnly" then
        result = { "left", "leftForward" }
    elseif filter == "rightOnly" then
        result = { "right", "rightForward" }
    elseif filter == "sides" then
        result = { "left", "right", "leftForward", "rightForward" }
    else
        result = { "left", "right", "leftForward", "rightForward", "forward" }
    end
    if GKCfg.backRecovery and filter == "auto" then
        local height = f.state.Position.Y - f.rootCF.Position.Y
        local flatGap = GKFlat(f.state.Position - f.rootCF.Position).Magnitude
        local passed = (f.state.Position - f.rootCF.Position):Dot(f.context.forward) < GKCfg.passedDepth
        local high = height > GKM.Hitboxes.AirReceive.Size.Y * GKCfg.airHighFraction
        local overhead = height > GKCfg.overheadHeight and flatGap <= GKCfg.overheadRange
        if passed or high or overhead or (f.eta and f.eta <= GKCfg.urgentWindow) then
            table.insert(result, "back")
            table.insert(result, "leftBack")
            table.insert(result, "rightBack")
        end
    end
    return result
end

-- Reject dives whose predicted trajectory would cross the keeper-area boundary.
GKS.diveStaysInZone=function(frame,plan)
 if not frame or not frame.context or not plan or not plan.direction then return false end
 local duration=tonumber(GKM.Dive.Constants.DurationSeconds) or 0.875
 for step=0,8 do
  local t=(plan.delay or 0)+duration*step/8
  local ok,cf=pcall(GKDiveRoot,frame,plan,t)
  if not ok or not cf or not GKS.zoneContains(frame.context,cf.Position,1) then return false end
 end
 return true
end

local function GKMakeDive(f, kind, delay, name)
    local token = GK_DirectionToken[name] or name
    local basis = CFrame.lookAt(f.rootCF.Position, f.rootCF.Position + f.context.forward)
    local choice = GKM.Dive.GetDirectionChoiceByName(token)
    local origin = kind == "JUMP_DIVE" and GKJumpedRoot(f, delay, GKS.queueEstimate)
        or GKNaturalRoot(f, delay)
    return {
        kind = kind, delay = delay, name = name, token = token, choice = choice,
        direction = GKM.Dive.GetWorldDirection(choice, basis, f.context.forward),
        origin = origin, basis = basis, queueDelay = GKS.queueEstimate,
    }
end

local function GKPrepareAssist(f, plan)
    local ok, assist = pcall(GKM.Assist.GetAssist, f.state, f.world,
        { CFrame = plan.origin, Position = plan.origin.Position },
        plan.direction, f.at + plan.delay)
    if not ok or type(assist) ~= "table" then return nil end
    assist = table.clone(assist)
    if plan.kind == "DIVE" and plan.delay == 0 then
        pcall(GKM.Assist.DropBlockedLaunchYaw, f.root, plan.direction, assist)
    end
    return assist
end

local function GKCost(plan, hit)
    if plan.kind == "HOLD" then return GKCfg.costHold end
    local cost = plan.kind == "JUMP_DIVE" and GKCfg.costJumpDive
        or (plan.kind == "JUMP" and GKCfg.costJump or GKCfg.costDive)
    if plan.name == "back" or plan.name == "leftBack" or plan.name == "rightBack" then
        cost = cost + GKCfg.costRearPenalty
    end
    -- Prefer a side save when two valid plans have comparable contact.
    if plan.name == "forward" then cost = cost + 0.65 end
    return cost + plan.delay * GKCfg.costDelayWeight
        - (hit.clearance or 0) * GKCfg.costClearanceWeight
        + hit.time * GKCfg.costTimeWeight
end

local function GKEvaluateDive(f, kind, delay, name, points, prepared, allowAssist)
    local base = prepared or GKMakeDive(f, kind, delay, name)
    if not GKS.diveStaysInZone(f,base) then return nil end
    base.useAssist = false
    local hit
    if prepared then
        hit = base.rawContact
        base.rawContact = nil
        if hit and not hit.time then hit = nil end
    else
        hit = GKInspect(f, base, points, true)
    end
    local best
    if hit then
        base.contact = hit
        base.score = GKCost(base, hit)
        best = base
    end
    if allowAssist == false then return best end
    local assist = GKPrepareAssist(f, base)
    if assist then
        local corrected = table.clone(base)
        corrected.assist = assist
        corrected.useAssist = true
        local correctedHit = GKS.diveStaysInZone(f,corrected) and GKInspect(f, corrected, points, true)
        if correctedHit then
            corrected.contact = correctedHit
            corrected.score = GKCost(corrected, correctedHit)
            if not best or corrected.score < best.score - GKCfg.assistImproveMargin then best = corrected end
        end
    end
    return best
end

local function GKChoose(candidates)
    table.sort(candidates, function(a, b)
        if a.score ~= b.score then return a.score < b.score end
        if a.contact.time ~= b.contact.time then return a.contact.time < b.contact.time end
        return tostring(a.name or a.kind) < tostring(b.name or b.kind)
    end)
    return candidates[1]
end

local function GKPlan(f)
    local began = os.clock()
    GKS.lastBallHeight = f.state.Position.Y - f.rootCF.Position.Y
    GKS.lastLateralGap = math.abs((f.state.Position - f.rootCF.Position):Dot(f.context.right))

    local urgent = GKNum(f.eta) and f.eta <= GKCfg.urgentWindow
    local budget = math.max(GKCfg.planBudgetFloor, f.eta * GKCfg.planBudgetFraction)
    local allowAssist = not (urgent and GKCfg.urgentSkipAssist)
    local delayedCap = urgent and math.min(GKCfg.delayedCap, GKCfg.urgentDelayedCap) or GKCfg.delayedCap
    local function spent() return os.clock() - began end

    local horizon = math.min(GKCfg.diveWindow, f.eta - GKCfg.goalBuffer)
    if horizon <= GKCfg.tiny then return nil end
    local points = GKSampleFlight(f, horizon)

    local function refine(plan)
        if not GKCfg.refineWinnerAssist or allowAssist then return plan end
        if not plan or plan.kind ~= "DIVE" or plan.useAssist then return plan end
        local assist = GKPrepareAssist(f, plan)
        if not assist then return plan end
        local corrected = table.clone(plan)
        corrected.assist = assist
        corrected.useAssist = true
        if not GKS.diveStaysInZone(f,corrected) then return plan end
        local hit = GKInspect(f, corrected, points, true)
        if hit and (hit.clearance or 0) > (plan.contact.clearance or 0) then
            corrected.contact = hit
            corrected.score = GKCost(corrected, hit)
            return corrected
        end
        return plan
    end

    local hold = { kind = "HOLD", delay = 0 }
    local holdFrame = f
    if GKS.moveOwned then
        holdFrame = table.clone(f)
        holdFrame.movementVelocity = Vector3.zero
    end
    local holdRaw = GKInspect(holdFrame, hold, points, false)
    if f.passIntercept and holdRaw and holdRaw.time and (holdRaw.clearance or 0) >= GKCfg.holdMinClearance then
        hold.contact = holdRaw
        hold.score = GKCost(hold, holdRaw)
        return hold
    end

    if GKS.jump and not GKCfg.jumpDive then return nil end

    local candidates = {}
    local predictedHeight=f.goalPosition and f.goalPosition.Y-f.rootCF.Position.Y or GKS.lastBallHeight
    local predictedSide=f.goalPosition and math.abs((f.goalPosition-f.rootCF.Position):Dot(f.context.right)) or GKS.lastLateralGap
    local jumpAvailable = GKCfg.highJumps and not GKS.jump and f.landed
        and os.clock() >= GKS.nextJumpAt and f.jumpSpeed > 0
        and math.max(GKS.lastBallHeight,predictedHeight) >= GKCfg.jumpMinHeight
        and math.min(GKS.lastLateralGap,predictedSide) <= GKCfg.jumpMaxLateral
    if jumpAvailable then
        local jump = { kind = "JUMP", delay = 0, queueDelay = GKS.queueEstimate }
        local raw = GKInspect(f, jump, points, false)
        if raw and raw.time then
            jump.contact = raw
            jump.score = GKCost(jump, raw)
            candidates[#candidates + 1] = jump
        end
    end

    local directions = GKDirections(f)
    local rescue = {}
    for _, name in ipairs(directions) do
        local probe = GKMakeDive(f, "DIVE", 0, name)
        local raw = GKInspect(f, probe, points, false)
        if raw then rescue[#rescue + 1] = { name = name, miss = raw.miss } end
        probe.rawContact = raw
        local plan = GKEvaluateDive(f, "DIVE", 0, name, points, probe, allowAssist)
        if plan then candidates[#candidates + 1] = plan end
    end
    if #candidates > 0 then return refine(GKChoose(candidates)) end

    if GKCfg.assistRescue and not allowAssist and #rescue > 0 then
        table.sort(rescue, function(a, b) return a.miss < b.miss end)
        local limit = math.min(GKCfg.assistRescueCount, #rescue)
        for index = 1, limit do
            if spent() > budget then break end
            local plan = GKEvaluateDive(f, "DIVE", 0, rescue[index].name, points, nil, true)
            if plan then candidates[#candidates + 1] = plan end
        end
        if #candidates > 0 then return GKChoose(candidates) end
    end

    if spent() > budget then return nil end

    local possible = {}
    local function consider(kind, delay, name)
        if delay >= horizon - GKCfg.delayCandidateEpsilon then return end
        local plan = GKMakeDive(f, kind, delay, name)
        local raw = GKInspect(f, plan, points, false)
        if raw then
            plan.rawMiss = raw.miss
            plan.rawContact = raw
            possible[#possible + 1] = plan
        end
    end
    for _, name in ipairs(directions) do
        for _, delay in ipairs(GKCfg.delayCandidates) do
            consider("DIVE", delay, name)
        end
        if jumpAvailable and GKCfg.jumpDive then
            for _, age in ipairs(GKCfg.jumpDiveAges) do
                consider("JUMP_DIVE", GKS.queueEstimate + age, name)
            end
        end
    end
    table.sort(possible, function(a, b)
        local av = a.rawMiss + (a.kind == "JUMP_DIVE" and GKCfg.sortJumpDivePenalty or 0) + a.delay * GKCfg.sortDelayWeight
        local bv = b.rawMiss + (b.kind == "JUMP_DIVE" and GKCfg.sortJumpDivePenalty or 0) + b.delay * GKCfg.sortDelayWeight
        if av ~= bv then return av < bv end
        return a.name < b.name
    end)

    local checked = 0
    for _, candidate in ipairs(possible) do
        if checked >= delayedCap or spent() > budget then break end
        checked += 1
        local plan = GKEvaluateDive(f, candidate.kind, candidate.delay, candidate.name, points, candidate, allowAssist)
        if plan then candidates[#candidates + 1] = plan end
    end

    if #candidates > 0 then return refine(GKChoose(candidates)) end
    return nil
end

local function GKConfirmHold(f)
    local fresh = GKSnapshot(f.character, f.root, f.humanoid)
    if not fresh or not fresh.eta or fresh.eta <= 0
        or fresh.flightKey ~= f.flightKey
        or fresh.context.goal ~= f.context.goal then
        GKS.lastFrame = nil
        GKS.nextPlanAt = 0
        return false
    end
    if GKBlocked(fresh.character, fresh.root) then return false end
    local horizon = math.min(GKCfg.diveWindow, fresh.eta - GKCfg.goalBuffer)
    local hit
    if horizon > GKCfg.tiny then
        hit = GKInspect(fresh, { kind = "HOLD", delay = 0 }, GKSampleFlight(fresh, horizon), true)
    end
    if not hit or (hit.clearance or 0) < GKCfg.holdMinClearance then
        GKS.lastFrame = nil
        GKS.nextPlanAt = 0
        return false
    end
    fresh.plannerAnchor = os.clock()
    GKS.lastFrame = fresh
    GKS.nextPlanAt = math.min(GKS.nextPlanAt, GKPlannerDeadline(fresh, { kind = "HOLD" }))
    return true
end

local function GKPathBlocked(from, delta, exclusions)
    if delta.Magnitude <= GKCfg.divePathMin then return false end
    return not GKPathFree(from, delta, exclusions)
end

local function GKRequestDive(f, plan, force)
    if plan.kind ~= "DIVE" or plan.delay ~= 0 then return false end
    if os.clock() - f.readClock > GKCfg.plannerSampleMaxAge then return false end
    if os.clock() < GKS.nextActionAt then return false end
    if GKBlocked(f.character, f.root) then return false end
    if GKS.controller then return false end
    if GKS.jump then
        if GKS.jump.airborne then
            if os.clock() - (GKS.jump.launched or 0) < GKCfg.airborneDiveBlock then return false end
        else
            GKReleaseJump()
        end
    end
    if GKS.moveOwned then GKStopMove() end

    local fresh = GKSnapshot(f.character, f.root, f.humanoid)
    if fresh and not GKSameTrajectory(f.sourceTrajectory, fresh.sourceTrajectory) then
        GKNoteReplan()
        return false
    end
    if not fresh or not fresh.eta then return false end
    if fresh.flightKey ~= f.flightKey or fresh.context.goal ~= f.context.goal then return false end

    local commit = GKMakeDive(fresh, "DIVE", 0, plan.name)
    if plan.useAssist then commit.assist = GKPrepareAssist(fresh, commit) end
    if not GKS.diveStaysInZone(fresh,commit) then return false end

    local hit
    if not force then
        local horizon = math.min(GKM.Dive.Constants.HitboxCurveSeconds, fresh.eta - GKCfg.goalBuffer)
        if horizon <= GKCfg.tiny then return false end
        local flight = GKSampleFlight(fresh, horizon)
        hit = GKInspect(fresh, commit, flight, true)
        if not hit and commit.assist then
            commit.assist = nil
            hit = GKInspect(fresh, commit, flight, true)
        end
        if not hit then return false end
    end

    local exclusions = GKExclusions(fresh.character)
    local contactTime = hit and hit.time or GKCfg.diveContactFloor
    local targetCF = GKDiveRoot(fresh, commit, contactTime)
    if not force and fresh.eta > GKCfg.diveBypassEta
        and GKFlat(fresh.state.Position - fresh.root.Position).Magnitude > GKCfg.diveBypassRange
        and GKPathBlocked(fresh.root.Position, targetCF.Position - fresh.root.Position, exclusions) then
        local side = GKDetourSide(fresh.root, fresh.context, exclusions)
        if side then
            GKS.pushSide = side
            GKS.pushUntil = os.clock() + IS_Tune.ObstaclePush
        end
        return false
    end

    GKS.leaseId = GKS.leaseId + 1
    local lockName = "IS_AutoGK." .. tostring(GKS.leaseId)
    GKS.nextActionAt = os.clock() + GKM.Dive.Constants.RepeatDelaySeconds

    local ok = pcall(function()
        GKS.lockName = lockName
        GKS.lockHeld = true
        GKM.Movement.LockMovement(lockName)
        local controller = GKM.Dive.Run(fresh.root, fresh.humanoid, commit.choice,
            function() return commit.basis end,
            {
                Assist = commit.assist,
                StartedAt = fresh.at,
                Finish = function() GKFinishMotion(false) end,
            })
        assert(controller, "Dive controller refused")
        GKS.controller = controller
        local motion = GKM.Dive.GetMotionSample(fresh.root)
        assert(motion, "No motion sample")
        local command = GKM.Actions.GoalkeeperDive({
            AimDirection = commit.direction,
            DirectionName = commit.token,
            DiveMotion = motion,
            ShotTime = fresh.at,
        })
        local sent = GKM.Protocol.Send(command)
        assert(GKNum(sent) and command.ActionId == sent, "Sender returned unexpected id")
        GKS.pending = { id = sent, ballId = fresh.ballId }
        pcall(GKM.Presentation.Play, fresh.character, commit.token, fresh.at)
    end)

    if not ok then
        GKFinishMotion(true)
        GKS.pending = nil
        return false
    end
    GKReleaseJump()
    return true
end

local function GKEmergencyDive(f)
    if not f.eta or f.eta > GKCfg.emergencyEta then return false end
    local ballGap = GKFlat(f.state.Position - f.root.Position)
    if ballGap.Magnitude > GKCfg.emergencyRange or ballGap.Magnitude <= GKCfg.tiny then return false end
    local lead=math.clamp(f.eta*0.35,0,0.10)
    local offset = GKFlat(f.state.Position + f.state.Velocity*lead - f.root.Position)
    if offset.Magnitude <= GKCfg.tiny then offset=ballGap end
    local box = GKM.Hitboxes.AirReceive
    if box and GKVec(box.Size) then
        local height = f.state.Position.Y - f.root.Position.Y
        if height > box.Size.Y + GKCfg.emergencyHeightMargin then return false end
    end
    local forward = offset:Dot(f.context.forward)
    local side = offset:Dot(f.context.right)
    local name
    if math.abs(side) > math.abs(forward) then
        name = side > 0 and "right" or "left"
    else
        name = forward > 0 and "forward" or "back"
    end
    return GKRequestDive(f, GKMakeDive(f, "DIVE", 0, name), true)
end

local function GKDesperationShot(f)
    if not f or f.passIntercept or not f.eta or f.eta<=0 or f.eta>0.65
        or GKS.controller or os.clock()<GKS.nextActionAt then return false end
    if not GKVec(f.state.Position) or not GKVec(f.state.Velocity) then return false end
    local offset=GKFlat(f.state.Position-f.root.Position)
    local velocity=GKFlat(f.state.Velocity)
    if offset.Magnitude>45 then return false end
    local speed2=velocity:Dot(velocity)
    local t=speed2>1 and math.clamp(-offset:Dot(velocity)/speed2,0,math.min(0.30,f.eta)) or 0
    local aim=offset+velocity*t
    if aim.Magnitude<0.2 then aim=offset end
    if aim.Magnitude<0.2 and f.goalPosition then aim=GKFlat(f.goalPosition-f.root.Position) end
    if aim.Magnitude<0.2 then aim=f.context.forward end
    local target=GKUnit(aim,f.context.forward)
    local candidates={}
    for _,name in ipairs(GKDirections(f)) do
        local ok,plan=pcall(GKMakeDive,f,"DIVE",0,name)
        if ok and plan and plan.direction and GKS.diveStaysInZone(f,plan) then
            candidates[#candidates+1]={plan=plan,score=GKUnit(plan.direction):Dot(target)}
        end
    end
    table.sort(candidates,function(x,y)return x.score>y.score end)
    for _,candidate in ipairs(candidates) do
        if GKRequestDive(f,candidate.plan,true) then return true end
    end
    return false
end

local function GKOverheadThreat(f)
    if not f or f.wallShot or not f.eta or f.eta<=0 or f.eta>0.65
        or not f.landed or not f.jumpSpeed or f.jumpSpeed<=0
        or not GKVec(f.state.Position) or not GKVec(f.state.Velocity) then return false end
    local delta=GKFlat(f.state.Position-f.root.Position)
    local velocity=GKFlat(f.state.Velocity)
    local speed2=velocity:Dot(velocity)
    local t=speed2>1 and math.clamp(-delta:Dot(velocity)/speed2,0,math.min(0.5,f.eta)) or 0
    local point=f.state.Position
    if t>0 and GKM.Physics and type(GKM.Physics.GetStateAtTime)=="function" then
        local ok,future=pcall(GKM.Physics.GetStateAtTime,f.state,f.at+t,f.world,{})
        if ok and type(future)=="table" and GKVec(future.Position) then point=future.Position end
    end
    local box=GKM.Hitboxes and GKM.Hitboxes.AirReceive
    local halfX=box and GKVec(box.Size) and box.Size.X*0.5 or 2
    local halfY=box and GKVec(box.Size) and box.Size.Y*0.5 or 2
    local radius=GKNum(f.radius) and f.radius or 0
    local horizontal=GKFlat(point-f.root.Position).Magnitude
    local height=point.Y-f.root.Position.Y
    local jumpRise=f.gravity and f.gravity>0 and f.jumpSpeed*f.jumpSpeed/(2*f.gravity) or 0
    return horizontal<=math.max(3,halfX+radius+0.5) and height>=1.5
        and height<=jumpRise+halfY+radius+0.5
end

local function GKRequestJump(f, plan, allowOverheadFallback)
    if not GKCfg.highJumps or f.jumpSpeed <= 0 then return false end
    if plan.kind == "JUMP_DIVE" and not GKCfg.jumpDive then return false end
    if GKS.jump or os.clock() < GKS.nextJumpAt or not f.landed then return false end
    if GKBlocked(f.character, f.root) then return false end
    if GKS.moveOwned then
        GKStopMove()
        GKS.nextPlanAt = 0
    end
    local fresh = GKSnapshot(f.character, f.root, f.humanoid)
    if fresh and not GKSameTrajectory(f.sourceTrajectory, fresh.sourceTrajectory) then
        GKNoteReplan()
        return false
    end
    if not fresh then return false end
    if fresh then
        if not fresh.eta or fresh.eta <= 0 or fresh.flightKey ~= f.flightKey
            or fresh.context.goal ~= f.context.goal
            or not fresh.landed or fresh.jumpSpeed <= 0 then
            return false
        end
        local recheck
        if plan.kind == "JUMP_DIVE" then
            recheck = GKMakeDive(fresh, "JUMP_DIVE", plan.delay, plan.name)
            if plan.useAssist then recheck.assist = GKPrepareAssist(fresh, recheck) end
            if not GKS.diveStaysInZone(fresh,recheck) then return false end
        else
            recheck = { kind = "JUMP", delay = 0, queueDelay = GKS.queueEstimate }
        end
        local horizon = math.min(GKCfg.diveWindow, fresh.eta - GKCfg.goalBuffer)
        if horizon <= GKCfg.tiny then return false end
        if not GKInspect(fresh, recheck, GKSampleFlight(fresh, horizon), true)
            and not (allowOverheadFallback and plan.kind=="JUMP" and GKOverheadThreat(fresh)) then return false end
        f = fresh
        f.plannerAnchor = os.clock()
    end
    local ok, requested = pcall(GKM.Movement.Jump)
    GKS.nextJumpAt = os.clock() + GKCfg.jumpCooldown
    if not ok or not requested then
        pcall(GKM.Movement.ReleaseJump)
        return false
    end
    GKS.jump = {
        requested = os.clock(), initialY = f.root.Position.Y,
        character = f.character, root = f.root, flightKey = f.flightKey,
    }
    return true
end

local function GKUpdateJump(char, root, hum)
    local j = GKS.jump
    if not j then return end
    if j.character ~= char or not root.Parent then
        GKReleaseJump()
        return
    end
    local okLanded, landed = pcall(GKM.Controllers.IsLanded, char, hum)
    if root.AssemblyLinearVelocity.Y > GKCfg.jumpVelocityMin
        and root.Position.Y > j.initialY + GKCfg.jumpTakeoffRise
        and not (okLanded and landed) then
        if not j.airborne then
            local delay = math.clamp(os.clock() - j.requested, GKCfg.jumpTakeoffDelayMin, GKCfg.jumpTakeoffDelayMax)
            GKS.queueEstimate = GKS.queueEstimate * GKCfg.jumpQueueBlend + delay * GKCfg.jumpQueueNew
            j.launched = os.clock()
            j.airborne = true
        end
        pcall(GKM.Movement.ReleaseJump)
    elseif not j.airborne and os.clock() - j.requested > GKCfg.jumpRequestTimeout then
        GKReleaseJump()
    elseif j.airborne and okLanded and landed then
        GKS.jump = nil
    end
end

local function GKCarrier(root, context)
    local okOwner, owner = GKMatchOwner()
    if not okOwner or not GKNum(owner) or owner == IS_LocalPlayer.UserId then return nil end
    local okActor, actor = pcall(GKM.Actors.GetByUserId, owner)
    if not okActor or not actor then return nil end
    local okChar, target = pcall(GKM.Actors.GetCharacter, actor)
    if not okChar or not target or not target.Parent then return nil end
    local hum = IS_Humanoid(target)
    local targetRoot = IS_Root(target)
    if not hum or not targetRoot or hum.Health <= 0 then return nil end
    local okKeeper, keeper = pcall(GKM.Match.IsGoalkeeperCharacter, target)
    if okKeeper and keeper then return nil end
    if context.mode ~= "PRACTICE" then
        local okMine, mine = pcall(GKM.Teams.GetActorTeamName, IS_LocalPlayer)
        local okTheirs, theirs = pcall(GKM.Teams.GetActorTeamName, actor)
        if not okMine or not okTheirs or mine == nil or mine == theirs then return nil end
    end
    local okPos, position = pcall(GKM.Motion.GetPosition, target)
    local okVel, velocity = pcall(GKM.Motion.GetVelocity, target)
    local okBall, ballPosition = GKMatchBallPosition()
    if not okPos or not GKVec(position) then return nil end
    if not okVel or not GKVec(velocity) then velocity = Vector3.zero end
    if not okBall or not GKVec(ballPosition) then return nil end
    if (ballPosition - position).Magnitude > GKCfg.carrierBallGap then return nil end
    local okLanded, landed = pcall(GKM.Controllers.IsLanded, target, hum)
    local okFloor, floorY = pcall(GKM.Grounding.GetStandingY, hum, targetRoot)
    if not okFloor or not GKNum(floorY) then floorY = targetRoot.Position.Y end
    GKS.lastOppCarrierAt=os.clock()
    return {
        owner = owner, target = target, root = targetRoot, humanoid = hum,
        position = position, velocity = velocity, ball = ballPosition,
        landed = okLanded and landed == true,
        floorY = floorY, halfWidth = GKGoalHalfWidth(context),
    }
end

local function GKCarrierBallAt(carrier, t)
    local linear = carrier.ball + carrier.velocity * t
    local y = linear.Y - GKCfg.half * IS_Workspace.Gravity * t * t
    if GKNum(carrier.floorY) and y < carrier.floorY then y = carrier.floorY end
    return Vector3.new(linear.X, y, linear.Z)
end

local function GKCoverTarget(context, carrier, root)
    local lead = GKFlat(carrier.velocity) * GKCfg.coverLead
    if lead.Magnitude > GKCfg.coverLeadCap then lead = lead.Unit * GKCfg.coverLeadCap end
    local aimBall = carrier.ball + lead
    local offset = aimBall - context.goal.Position
    local depthAhead = offset:Dot(context.forward)
    local lateral = offset:Dot(context.right)
    local width = GKGoalHalfWidth(context)
    GKS.coverPressing = false
    local wideness = math.clamp(math.abs(lateral) / math.max(width, 1), 0, 1)
    local lean = math.clamp((wideness - GKCfg.wideThreshold) / math.max(GKCfg.wideRamp, 0.01), 0, 1) * GKCfg.wideLean
    local keeperGap = GKFlat(aimBall - root.Position).Magnitude
    local safe = GKBarricadeDepth(context)
    if depthAhead <= GKCfg.coverMinGap or depthAhead > GKCfg.coverRange then return nil end
    if math.abs(lateral) > width + GKCfg.coverWideMargin then return nil end
    if keeperGap <= GKCfg.pressRange then
        local idle = GKFlat(carrier.velocity).Magnitude < GKCfg.idleSpeed
        local gap = idle and GKCfg.idlePressGap or GKCfg.pressGap
        local press = aimBall - context.forward * gap
        local rel = press - context.goal.Position
        local limit = math.max(GKCfg.half, width - GKCfg.pressSideInset)
        local d = math.clamp(rel:Dot(context.forward), 1, GKCfg.pressDepthCap)
        d = math.max(d, math.min(safe, d + GKCfg.safeDepthPushCap))
        local s = math.clamp(rel:Dot(context.right), -limit, limit)
        GKS.coverPressing = true
        return context.goal.Position + context.forward * d + context.right * s
    end
    local near = depthAhead <= GKCfg.closeDepth
    local reach = math.min(GKCfg.comeOutMax, depthAhead - GKCfg.coverMinGap)
    local stand
    if near then
        stand = reach
    else
        local centrality = math.clamp(1 - math.abs(lateral) / (width + GKCfg.centralityWidthPad), 0, 1)
        stand = GKCfg.comeOutMin + (reach - GKCfg.comeOutMin) * centrality
    end
    stand = math.clamp(stand, GKCfg.comeOutMin, reach)
    if lean > 0 then
        stand = math.max(GKCfg.half, stand + (GKCfg.wideDepthCap - stand) * lean)
    end
    stand = math.max(stand, math.min(safe, stand + GKCfg.safeDepthPushCap))
    if stand <= 1 then return nil end
    local toLeft = Vector3.new(-width - lateral, 0, -depthAhead)
    local toRight = Vector3.new(width - lateral, 0, -depthAhead)
    local bisector = toLeft.Unit + toRight.Unit
    if math.abs(bisector.Z) < GKCfg.tiny then return nil end
    local shift = lateral + (stand - depthAhead) * bisector.X / bisector.Z
    local distanceFactor = math.clamp(GKCfg.rushRange / math.max(depthAhead, 1), GKCfg.farLateralFloor, 1)
    shift = shift * GKCfg.lateralCommit * distanceFactor
    local limit = math.max(GKCfg.half, width - GKCfg.coverSideInset)
    if lean > 0 then
        local nearPost = math.clamp(lateral, -limit, limit)
        shift = shift + (nearPost - shift) * lean
    end
    local currentSide = (root.Position - context.goal.Position):Dot(context.right)
    local drift = near and GKCfg.closeDrift or GKCfg.idleDrift
    shift = math.clamp(math.clamp(shift, currentSide - drift, currentSide + drift), -limit, limit)
    return context.goal.Position + context.forward * stand + context.right * shift
end

local function GKPosition(f, dt)
    if not GKS.allowPositioning or not GKCfg.positionAssist then
        GKStopMove()
        return
    end
    if GKS.jump or GKS.controller then return end
    if GKCfg.manualFirst and GKInputActive() then
        GKS.manualMoveUntil = os.clock() + GKCfg.manualGrace
        GKS.posActive = false
        GKStopMove()
        return
    end
    if os.clock() < GKS.manualMoveUntil then
        GKStopMove()
        return
    end
    local frameAge = os.clock() - f.readClock
    if not f.gapHold and frameAge >= GKCfg.stateGapGrace then
        GKStopMove()
        return
    end
    if not f.gapHold and frameAge >= GKCfg.frameAge then return end
    if GKBlocked(f.character, f.root) then return end
    local okLanded, landed = pcall(GKM.Controllers.IsLanded, f.character, f.humanoid)
    if not okLanded or not landed then return end

    local context = f.context
    local exclusions = GKExclusions(f.character)

    local goal = context.goal.Position
    local halfWidth = math.max(GKCfg.half, GKGoalHalfWidth(context) - GKCfg.halfWidthInset)
    local remaining = f.eta and (f.eta - math.max(0, os.clock() - f.readClock)) or nil
    local threat = remaining ~= nil and remaining > 0 and f.goalPosition ~= nil
    local coverage = f.coverTarget ~= nil
    local urgent = threat and remaining <= GKCfg.lateRemaining

    local safe = 0
    if not urgent then
        safe = GKBarricadeDepth(context)
    end

    if coverage and not GKCfg.preShotCover then
        GKStopMove()
        return
    end
    if f.eta and not threat and not coverage then
        GKStopMove()
        return
    end

    local keeperDepth = (f.root.Position - goal):Dot(context.forward)
    local escaping = safe > 0 and keeperDepth < safe - 0.4

    local target, key
    if escaping then
        local lateral = math.clamp((f.root.Position - goal):Dot(context.right), -halfWidth, halfWidth)
        target = goal + context.forward * safe + context.right * lateral
        key = "ESCAPE:" .. tostring(context.goal)
    elseif coverage then
        target = f.coverTarget
        key = "COVER:" .. tostring(context.goal) .. ":" .. tostring(f.coverOwner)
    else
        local depth = GKCfg.homeDepth
        local lateral
        if threat then
            local crossing = (f.goalPosition - goal):Dot(context.right)
            local current = (f.root.Position - goal):Dot(context.right)
            lateral = math.clamp(crossing, current - GKCfg.lateralStep, current + GKCfg.lateralStep)
            if f.state.Position.Y - f.root.Position.Y > GKCfg.highBallHeight then
                depth = math.max(GKCfg.highBallDepthMin, depth - GKCfg.highBallDepthDrop)
            end
        else
            local ballOffset = f.state.Position - goal
            local ballDepth = ballOffset:Dot(context.forward)
            if ballDepth > 0 then
                depth = math.clamp(GKCfg.closeDepthFloor + ballDepth * GKCfg.closeDepthScale,
                    GKCfg.closeDepthFloor, GKCfg.homeDepth)
            end
            lateral = ballOffset:Dot(context.right) * depth / math.max(depth, ballDepth)
        end
        if safe > 0 then
            depth = math.max(depth, math.min(safe, depth + GKCfg.safeDepthPushCap))
        end
        lateral = math.clamp(lateral, -halfWidth, halfWidth)
        target = goal + context.forward * depth + context.right * lateral
        key = "SHOT:" .. tostring(context.goal) .. ":" .. f.flightKey
    end

    if not threat and not coverage and not escaping then
        target = goal + context.forward * GKCfg.homeDepth
    end
    -- Hold nearer the middle during buildup; preserve the full target for actual shots.
    if not threat and not escaping then
        local lateralOffset = (target - goal):Dot(context.right)
        target = target - context.right * lateralOffset * 0.12
    end
    if not urgent and not escaping then
        target = GKClampTarget(f.root, target, exclusions)
    end

    target = GKS.clampZonePoint(context,target,4)
    if GKS.posKey ~= key then
        GKS.posKey = key
        GKS.posTarget = target
    elseif GKFlat(target - GKS.posTarget).Magnitude > GKCfg.targetDeadzone then
        local response = coverage and GKCfg.coverTargetResponse or GKCfg.targetResponse
        local alpha = threat and remaining < GKCfg.urgentAlphaRemaining and 1
            or (1 - math.exp(-math.clamp(dt, 0, GKCfg.dtClamp) / response))
        GKS.posTarget = GKS.posTarget:Lerp(target, alpha)
    end

    local errorVector = GKFlat(GKS.posTarget - f.root.Position)
    local distance = errorVector.Magnitude
    local deadzone = coverage and GKCfg.coverDeadzone
        or (threat and GKCfg.threatDeadzone or GKCfg.moveDeadzone)
    if distance <= deadzone then
        if GKS.moveOwned then GKStopMove() end
        GKS.posActive = false
        GKS.lastPosFrame = f
        return
    end
    GKS.posActive = true

    local depthError = errorVector:Dot(context.forward)
    local sideError = errorVector:Dot(context.right)

    local vector = errorVector
    local recovering = false
    if not escaping and not threat and depthError < -GKCfg.recoverDepth then
        vector = context.forward * depthError + context.right * sideError * GKCfg.recoverSideScale
        recovering = true
    elseif threat and remaining and remaining <= GKCfg.lateRemaining then
        vector = context.right * sideError + context.forward * depthError * GKCfg.lateDepthScale
    end
    if vector.Magnitude < GKCfg.vectorMinMagnitude then
        vector = errorVector
    end

    local ramp = escaping and GKCfg.escapeRamp or (recovering and GKCfg.recoverRamp or GKCfg.moveRamp)
    local speedFactor = math.clamp((distance - deadzone) / ramp, 0, 1)
    speedFactor = GKCfg.minMoveFactor + (1 - GKCfg.minMoveFactor) * speedFactor
    if distance < GKCfg.softStopDistance then
        speedFactor = speedFactor * (distance / GKCfg.softStopDistance)
    end
    speedFactor = math.clamp(speedFactor * (1 + math.sin(os.clock() * GKCfg.gaitRate) * GKCfg.gaitAmount), 0, 1)

    local direction = vector.Unit
    local previous = GKS.moveOwned
    if previous and previous.Magnitude > GKCfg.moveMinMagnitude then
        local oldDirection = previous.Unit
        if oldDirection:Dot(direction) >= GKCfg.turnResetDot then
            local alpha = 1 - math.exp(-math.clamp(dt, 0, GKCfg.dtClamp) / GKCfg.moveResponse)
            local turned = oldDirection:Lerp(direction, alpha)
            if turned.Magnitude > GKCfg.tiny then direction = turned.Unit end
        end
    end

    if not urgent and not escaping then
        local probeLength = math.min(distance, GKCfg.coverProbeDistance)
        local probeOrigin = f.root.Position
        local blocked = not GKPathFree(probeOrigin, direction * probeLength, exclusions)
        if blocked then
            local now = os.clock()
            local detour = GKS.detourSide
            if not detour or now >= GKS.detourUntil
                or not GKPathFree(probeOrigin, GKFlat(detour) * probeLength, exclusions) then
                detour = GKDetourSide(f.root, context, exclusions)
                GKS.detourSide = detour
                GKS.detourUntil = now + GKCfg.detourHold
            end
            if detour then
                local blended = direction * GKCfg.avoidKeep + detour * GKCfg.avoidBlend
                if blended.Magnitude > GKCfg.tiny then direction = blended.Unit end
            end
        else
            GKS.detourSide = nil
        end
    end

    GKS.lastPosFrame = f
    GKWriteMove(f.character, direction * speedFactor)
end

local function GKRushContact(carrier, plan, rootCF)
    local window = carrier.boxWindow and GKCfg.rushBoxContactWindow or GKCfg.rushContactWindow
    local horizon = math.min(window, GKM.Dive.Constants.HitboxCurveSeconds)
    local previousBall, previousRoot, previousTime = carrier.ball, rootCF, 0
    local time = 0
    local fake = { floorY = rootCF.Position.Y, radius = GKM.Physics.BallRadius }
    local box = GKM.Hitboxes.AirReceive
    local floorTime = carrier.close and 0 or GKCfg.diveContactFloor
    while time < horizon - GKCfg.tiny do
        time = math.min(horizon, time + GKCfg.rushSampleStep)
        local ballNow = GKCarrierBallAt(carrier, time)
        local rootNow = GKDiveRoot(fake, plan, time)
        local okHit, hit = pcall(GKM.Contacts.FindDiveSaveContact, IS_LocalPlayer, previousBall, ballNow, {
            StartRootCFrame = previousRoot,
            EndRootCFrame = rootNow,
            BallRadius = GKM.Physics.BallRadius,
        })
        if okHit and type(hit) == "table" and GKNum(hit.Alpha) then
            local contact = previousTime + (time - previousTime) * hit.Alpha
            if contact >= floorTime then return contact end
        end
        previousBall, previousRoot, previousTime = ballNow, rootNow, time
    end
    return nil
end

local function GKRushPathClear(carrier, plan, context, char)
    local exclusions = { char, carrier.target }
    local okBall, ball = pcall(GKM.Renderer.GetBall)
    if okBall and ball then table.insert(exclusions, ball) end
    local fake = { floorY = carrier.myRoot.Position.Y, radius = GKM.Physics.BallRadius }
    local previous = carrier.myRoot.Position
    local duration = GKM.Dive.Constants.DurationSeconds
    local time = 0
    while time < duration - GKCfg.tiny do
        time = math.min(duration, time + GKCfg.pathSampleStep)
        local position = GKDiveRoot(fake, plan, time).Position
        if not GKS.zoneContains(context,position,1) then return false end
        local rel = position - context.goal.Position
        local depth = rel:Dot(context.forward)
        if depth < GKCfg.pathDepthLow or depth > GKCfg.boxDepth + GKCfg.pathDepthHighPad then return false end
        if math.abs(rel:Dot(context.right)) > carrier.halfWidth + GKCfg.pathSidePad then return false end
        local travel = position - previous
        if travel.Magnitude > GKCfg.pathTravelMin then
            if not GKPathFree(previous, travel, exclusions) then return false end
        end
        previous = position
    end
    return true
end

local function GKRushPlan(carrier, rootCF, context, cameraCF, char)
    local aimPoint = carrier.ball + GKFlat(carrier.velocity) * GKCfg.rushLeadTime
    local flatTo = GKFlat(aimPoint - rootCF.Position)
    local toward = GKUnit(flatTo, context.forward)
    local best, fallback, aligned
    local keeperDepth = (rootCF.Position - context.goal.Position):Dot(context.forward)
    local carrierDepth = (carrier.position - context.goal.Position):Dot(context.forward)
    local depthDelta = carrierDepth - keeperDepth
    local straight = carrier.close == true or carrier.boxWindow == true
    for _, name in ipairs(GKCfg.rushDirections) do
        local token = GK_DirectionToken[name] or name
        local choice = GKM.Dive.GetDirectionChoiceByName(token)
        local direction = GKM.Dive.GetWorldDirection(choice, cameraCF, GKUnit(rootCF.LookVector))
        local forward = direction:Dot(context.forward)
        local side = direction:Dot(context.right)
        local filter = GKCfg.diveFilter
        local allowed = true
        if filter == "front" and forward < GKCfg.filterForwardMin then allowed = false end
        if filter == "leftOnly" and side > GKCfg.filterSideMax then allowed = false end
        if filter == "rightOnly" and side < GKCfg.filterSideMin then allowed = false end
        if filter == "sides" and math.abs(side) < GKCfg.filterSidesMin then allowed = false end

        local alignment = direction:Dot(toward)
        if allowed and flatTo.Magnitude > GKCfg.tiny then
            local along = flatTo:Dot(direction)
            local perp = (flatTo - direction * along).Magnitude
            if perp > GKCfg.rushMaxLateral then allowed = false end
        end
        if allowed and straight then
            if alignment < GKCfg.rushAlignMin then allowed = false end
            if depthDelta < -GKCfg.rushDepthGuard and forward > GKCfg.rushDepthAlign then allowed = false end
            if depthDelta > GKCfg.rushDepthGuard and forward < -GKCfg.rushDepthAlign then allowed = false end
        end
        if allowed and alignment > GKCfg.rushAlignFloor then
            local plan = {
                kind = "DIVE", name = name, token = token, choice = choice, direction = direction,
                origin = rootCF, delay = 0, assist = nil,
            }
            local contact = GKRushContact(carrier, plan, rootCF)
            local score
            if contact then
                if straight then
                    score = (1 - alignment) * GKCfg.rushAlignWeight + contact * GKCfg.rushContactWeight
                else
                    score = contact + GKCfg.rushScoreAlignPenalty * (1 - alignment)
                end
            else
                score = (1 - alignment) * GKCfg.rushAlignWeight + 0.6
            end
            if name == "forward" then score = score + 0.35 end
            plan.contact = contact
            plan.score = score
            if not aligned or alignment > aligned.align then
                aligned = { plan = plan, align = alignment }
            end
            if GKRushPathClear(carrier, plan, context, char) then
                if contact then
                    if not best or score < best.score then best = plan end
                elseif not fallback or score < fallback.score then
                    fallback = plan
                end
            end
        end
    end
    return best or fallback, aligned
end

-- Decide whether committing to a carrier is better than covering a possible
-- pass. This layer reads all known opponents, including match NPCs.
local function GKInSmallBox(carrier,context)
    if not carrier or not GKVec(carrier.ball) or not context or not context.goal then return false end
    local constants=GKM.Positioning and GKM.Positioning.Constants or {}
    local depthLimit=tonumber(constants.ClearDepth) or 13
    local halfWidth=GKNum(carrier.halfWidth) and carrier.halfWidth or GKGoalHalfWidth(context)
    local offset=carrier.ball-context.goal.Position
    local depth=offset:Dot(context.forward)
    return depth>=GKCfg.boxDepthLow and depth<=depthLimit and math.abs(offset:Dot(context.right))<=halfWidth*0.80
end

local function GKSmartRush(carrier,root,context,threats)
    local gap=GKFlat(carrier.ball-root.Position).Magnitude
    local depth=(carrier.ball-context.goal.Position):Dot(context.forward)
    local vel=GKFlat(carrier.velocity)
    local closing=0
    local toward=GKFlat(root.Position-carrier.position)
    if toward.Magnitude>0.1 then closing=vel:Dot(toward.Unit) end
    local receivers=0
    for _,other in ipairs(type(threats)=="table" and threats or {}) do
        if other.character~=carrier.target and other.opponent~=false and GKVec(other.pos) then
            local receiverDepth=(other.pos-context.goal.Position):Dot(context.forward)
            if receiverDepth>=0 and receiverDepth<=GKCfg.boxDepth+12 and GKFlat(other.pos-carrier.ball).Magnitude<=30 then
                receivers=receivers+1
            end
        end
    end
    if GKInSmallBox(carrier,context) and gap<=GKCfg.rushBoxRange then return true,receivers end
    if gap<=10.5 then return true,receivers end
    if vel:Dot(context.forward)>7 and closing<0 then return false,receivers end
    if receivers>0 then return gap<=10 and (depth<=15 or closing>3),receivers end
    return gap<=15 and (depth<=21 or closing>3),receivers
end

local function GKTryRush(char, root, hum)
    if not GKCfg.closeRush or GKS.jump or GKS.controller then return false end
    if os.clock() < GKS.rushScan then return false end
    GKS.rushScan = os.clock() + GKCfg.rushScan
    if os.clock() - GKS.rushSeen > GKCfg.rushSeenTimeout then GKS.rushKey = nil end
    if os.clock() < GKS.nextActionAt or os.clock() < GKS.manualMoveUntil or GKInputActive() then return false end
    if GKBlocked(char, root) then return false end

    local isKeeper = false
    local okKeeper, keeperFlag = pcall(GKM.Match.IsGoalkeeperCharacter, char)
    if okKeeper and keeperFlag == true then
        isKeeper = true
    elseif GKM.Role and type(GKM.Role.IsGoalkeeper) == "function" then
        local okRole, roleFlag = pcall(GKM.Role.IsGoalkeeper)
        isKeeper = okRole and roleFlag == true
    end
    if not isKeeper then return false end

    local okLanded, landed = pcall(GKM.Controllers.IsLanded, char, hum)
    if not okLanded or not landed then return false end

    local context = GKContext(root, nil)
    if not context then return false end
    local carrier = GKCarrier(root, context)
    if not carrier then return false end
    carrier.myRoot = root
    local threats={}
    if type(GKS.threatProvider)=="function" then
        local ok,value=pcall(GKS.threatProvider,char,root)
        if ok and type(value)=="table" then threats=value end
    end
    local shouldRush=GKSmartRush(carrier,root,context,threats)
    if not shouldRush then GKS.rushKey=nil;return false end
    if not GKCfg.airCarrier then
        if not carrier.landed or math.abs(carrier.velocity.Y) > GKCfg.carrierVerticalSpeed then return false end
    end

    local offset = GKFlat(carrier.ball - root.Position)
    local distance = offset.Magnitude
    if distance < GKCfg.carrierCloseMin then return false end

    local goal = context.goal.Position
    local theirDepth = (carrier.ball - goal):Dot(context.forward)
    local theirSide = (carrier.ball - goal):Dot(context.right)
    local insideBox = theirDepth >= GKCfg.boxDepthLow
        and theirDepth <= GKCfg.boxDepth + GKCfg.boxDepthMargin
        and math.abs(theirSide) <= carrier.halfWidth + GKCfg.pathSidePad
    carrier.boxWindow = insideBox
    local effectiveRange = insideBox and GKCfg.rushBoxRange or GKCfg.rushRange
    if distance > effectiveRange then return false end

    local close = distance <= GKCfg.rushCloseRange
    carrier.close = close
    if not close and not insideBox then
        if theirDepth < GKCfg.boxDepthLow or theirDepth > GKCfg.boxDepth + GKCfg.boxDepthHighPad then return false end
        if math.abs(theirSide) > carrier.halfWidth + GKCfg.pathSidePad then return false end
        local flatVelocity = GKFlat(carrier.velocity)
        if flatVelocity:Dot(context.forward) > GKCfg.carrierRunAway then return false end
        local closing = distance > 0.01 and -flatVelocity:Dot(offset.Unit) or 0
        local towardGoal = GKUnit(goal - carrier.position)
        local facing = GKUnit(carrier.root.CFrame.LookVector):Dot(towardGoal) > GKCfg.carrierFacing
        if closing < GKCfg.carrierClosing and not facing and carrier.landed then return false end
    end

    GKS.rushSeen = os.clock()
    local key = tostring(carrier.owner) .. ":" .. tostring(context.goal)
    if GKS.rushKey ~= key then
        GKS.rushKey = key
        GKS.rushSince = os.clock()
        if not close then return false end
    end
    if not close and os.clock() - GKS.rushSince < GKCfg.rushConfirm then return false end

    local cam = IS_Workspace.CurrentCamera
    local cameraCF = cam and cam.CFrame or root.CFrame
    local plan, aligned = GKRushPlan(carrier, root.CFrame, context, cameraCF, char)

    if not plan and close and aligned then
        local exclusions = GKExclusions(char)
        local probeLength = math.min(distance, GKCfg.rushProbeDistance)
        local probe = aligned.plan.direction * probeLength
        if probe.Magnitude > GKCfg.tiny
            and GKPathFree(root.Position + Vector3.new(0, 1, 0), probe, exclusions)
            and GKRushPathClear(carrier,aligned.plan,context,char) then
            plan = aligned.plan
        end
    end
    if not plan then return false end

    local current = GKCarrier(root, context)
    if not current or current.owner ~= carrier.owner then
        GKS.nextPlanAt = 0
        return false
    end
    if GKFlat(current.ball-carrier.ball).Magnitude > 2 then
        GKS.nextPlanAt = 0
        return false
    end
    if GKInputActive() or GKBlocked(char, root) then return false end
    local camNow = IS_Workspace.CurrentCamera
    local camNowCF = camNow and camNow.CFrame or root.CFrame
    local actualChoice = GKM.Dive.GetDirectionChoice(plan.direction, camNowCF, GKUnit(root.CFrame.LookVector))
    if GKUnit(camNowCF.LookVector):Dot(GKUnit(cameraCF.LookVector)) < GKCfg.cameraDotThreshold
        or actualChoice.Name ~= plan.choice.Name then
        current.myRoot=root
        current.boxWindow=carrier.boxWindow
        current.close=carrier.close
        local refreshed=GKRushPlan(current,root.CFrame,context,camNowCF,char)
        if not refreshed then return false end
        plan=refreshed
    end

    if GKS.moveOwned then GKStopMove() end
    GKS.allowPositioning = false
    local okBefore, previousMove = pcall(GKM.Controllers.GetMoveCommand, char)
    if not okBefore or not GKVec(previousMove) then return false end

    local wrote = false
    local ok, started = pcall(function()
        wrote = true
        GKM.Controllers.SetMoveCommand(char, plan.direction)
        local okRead, readBack = pcall(GKM.Controllers.GetMoveCommand, char)
        if not okRead or not GKVec(readBack) then return false end
        local selected = GKM.Dive.GetDirectionChoice(readBack, camNowCF, GKUnit(root.CFrame.LookVector))
        if selected.Name ~= plan.choice.Name then return false end
        local final = GKCarrier(root, context)
        if not final or final.owner ~= carrier.owner then GKS.nextPlanAt = 0;return false end
        if GKFlat(final.ball-current.ball).Magnitude > 2 then GKS.nextPlanAt = 0;return false end
        final.myRoot = root
        if not GKRushPathClear(final,plan,context,char) then return false end
        return GKM.Role.Dive()
    end)

    if wrote and char.Parent then
        local okRead, nowMove = pcall(GKM.Controllers.GetMoveCommand, char)
        if okRead and GKVec(nowMove) and nowMove.Magnitude > GKCfg.rushRestoreMin
            and nowMove.Unit:Dot(plan.direction) > GKCfg.moveDotThreshold then
            pcall(GKM.Controllers.SetMoveCommand, char, previousMove)
        end
    end
    GKS.moveOwned, GKS.moveChar = nil, nil
    GKS.rushKey = nil

    if not ok then
        GKS.rushKey = nil
        return false
    end
    if started ~= true then return false end
    if GKInSmallBox(carrier,context) then GKS.miniRushReturnUntil=os.clock()+2.8 end

    GKS.nextActionAt = os.clock() + GKM.Dive.Constants.RepeatDelaySeconds
    GKS.nextPlanAt = 0
    return true
end

-- Race only genuinely loose balls. Shots and wall-bound trajectories remain
-- with the existing save planner, and the keeper must stay in its zone.
local function GKLooseBallRace(char, root, frame)
    if not frame or frame.eta or frame.wallShot or not frame.context
        or not frame.state or not GKVec(frame.state.Position)
        or not GKVec(frame.state.Velocity) or not GKVec(root.Position)
        or not GKS.zoneContains(frame.context, frame.state.Position, 2)
        or type(GKS.threatProvider) ~= "function" then return false end
    local ok, opponents = pcall(GKS.threatProvider, char, root)
    if not ok or type(opponents) ~= "table" then return false end
    local distance = GKFlat(frame.state.Position - root.Position).Magnitude
    for _, opponent in ipairs(opponents) do
        if opponent.opponent ~= false then
            local pos = opponent.root and opponent.root.Position or opponent.pos
            if not GKVec(pos) then return false end
            if GKFlat(frame.state.Position - pos).Magnitude <= distance then return false end
        end
    end
    return true, distance
end

local function GKLooseBallCarrier(root, frame)
    return {
        ball = frame.state.Position, position = frame.state.Position,
        velocity = frame.state.Velocity, myRoot = root,
        floorY = frame.floorY, halfWidth = GKGoalHalfWidth(frame.context),
        close = true, boxWindow = true,
    }
end

local function GKTryLooseBallDive(char, root, hum, frame)
    if GKS.jump or GKS.controller or GKInputActive() or GKBlocked(char, root)
        or os.clock() < GKS.nextActionAt or os.clock() < GKS.manualMoveUntil then return false end
    local okLanded, landed = pcall(GKM.Controllers.IsLanded, char, hum)
    if not okLanded or not landed then return false end
    local fresh = GKSnapshot(char, root, hum)
    local winning, distance = GKLooseBallRace(char, root, fresh)
    if not winning or distance > 8 then return false end
    local carrier = GKLooseBallCarrier(root, fresh)
    local camera = IS_Workspace.CurrentCamera
    local cameraCF = camera and camera.CFrame or root.CFrame
    local plan = GKRushPlan(carrier, root.CFrame, fresh.context, cameraCF, char)
    if not plan or (not plan.contact and distance > 5.5) then return false end
    if GKS.moveOwned then GKStopMove() end
    local okBefore, previous = pcall(GKM.Controllers.GetMoveCommand, char)
    if not okBefore or not GKVec(previous) then return false end
    local wrote = false
    local ok, started = pcall(function()
        wrote = true
        GKM.Controllers.SetMoveCommand(char, plan.direction)
        local readOk, read = pcall(GKM.Controllers.GetMoveCommand, char)
        if not readOk or not GKVec(read) then return false end
        local currentCamera = IS_Workspace.CurrentCamera
        local currentCF = currentCamera and currentCamera.CFrame or root.CFrame
        local selected = GKM.Dive.GetDirectionChoice(read, currentCF, GKUnit(root.CFrame.LookVector))
        if selected.Name ~= plan.choice.Name then return false end
        local final = GKSnapshot(char, root, hum)
        local stillWinning = GKLooseBallRace(char, root, final)
        if not stillWinning or (final.state.Position - fresh.state.Position).Magnitude > 2 then return false end
        if not GKRushPathClear(GKLooseBallCarrier(root, final), plan, final.context, char) then return false end
        return GKM.Role.Dive()
    end)
    if wrote and char.Parent then
        local okRead, current = pcall(GKM.Controllers.GetMoveCommand, char)
        if okRead and GKVec(current) and current.Magnitude > GKCfg.rushRestoreMin
            and current.Unit:Dot(plan.direction) > GKCfg.moveDotThreshold then
            pcall(GKM.Controllers.SetMoveCommand, char, previous)
        end
    end
    GKS.moveOwned, GKS.moveChar = nil, nil
    if not ok or started ~= true then return false end
    GKS.nextActionAt = os.clock() + GKM.Dive.Constants.RepeatDelaySeconds
    GKS.nextPlanAt = 0
    return true
end

local function GKLooseBallTick(char, root, hum, frame)
    local winning, distance = GKLooseBallRace(char, root, frame)
    if not winning or GKS.jump or GKS.controller or GKInputActive()
        or os.clock() < GKS.manualMoveUntil then return false end
    GKS.allowPositioning = false
    if distance <= 8 and GKTryLooseBallDive(char, root, hum, frame) then return true end
    local delta = GKFlat(frame.state.Position - root.Position)
    if delta.Magnitude > 0.2 then GKWriteMove(char, delta.Unit) else GKStopMove() end
    GKS.nextPlanAt = 0
    return true
end

local function GKConnectObservers()
    local remotes = IS_ReplicatedStorage:FindFirstChild("Remotes")
    local ball = remotes and remotes:FindFirstChild("Ball")
    if not ball then return end

    local state = ball:FindFirstChild("State")
    if state and (state:IsA("RemoteEvent") or state:IsA("UnreliableRemoteEvent")) then
        local ok, connection = pcall(function()
            return state.OnClientEvent:Connect(function(payload)
                if not GK.Enabled or type(payload) ~= "table" then return end
                if payload.Kind == "Movement" or payload.Kind == "Removed" then
                    local okId,id=pcall(GKM.Renderer.GetMatchBallId)
                    if payload.Kind=="Movement" and (not okId or not id or id==0 or not payload.BallId or payload.BallId==id) then
                        GKS.lastBallReleaseAt=os.clock()
                    end
                    GKS.nextPlanAt = 0
                    return
                end
                if payload.Kind=="Owned" then GKS.lastBallReleaseAt=nil end
                if payload.Kind == "Owned" and payload.OwnerUserId == IS_LocalPlayer.UserId
                    and (payload.IsDiveCatch or payload.IsGoalkeeperJumpCatch) then
                    if GKS.pending and payload.BallId == GKS.pending.ballId then
                        GKS.pending = nil
                    end
                end
            end)
        end)
        if ok and connection then IS_Track(connection) end
    end

    local tackle = ball:FindFirstChild("Tackle")
    if tackle and (tackle:IsA("RemoteEvent") or tackle:IsA("UnreliableRemoteEvent")) then
        local ok, connection = pcall(function()
            return tackle.OnClientEvent:Connect(function(packet)
                if not GK.Enabled or type(packet) ~= "table" or type(packet.Command) ~= "table" then return end
                if packet.Protocol ~= "ActionCommand" or packet.Phase ~= "ExecuteRejected" then return end
                local expected = GKS.pending and GKS.pending.id
                if expected == nil or packet.Command.ActionId ~= expected then return end
                local delay = math.max(GKCfg.rejectCooldownFloor, tonumber(packet.CooldownRemainingSeconds) or GKCfg.rejectCooldownFloor)
                if GKNum(packet.CooldownEndsAt) then
                    delay = math.max(delay, packet.CooldownEndsAt - IS_Workspace:GetServerTimeNow())
                end
                GKS.nextActionAt = math.max(GKS.nextActionAt, os.clock() + delay)
                GKFinishMotion(true)
                if IS_LocalPlayer.Character then
                    pcall(GKM.Presentation.Stop, IS_LocalPlayer.Character)
                end
                GKS.pending = nil
            end)
        end)
        if ok and connection then IS_Track(connection) end
    end
end

local function GKReapplyMove()
    if not IS_Running or not GK.Enabled or not GK.Loaded or not GKS.allowed or not GKCfg.reapplyMove then return end
    local owned, char = GKS.moveOwned, GKS.moveChar
    if not owned or owned.Magnitude <= GKCfg.reapplyMinMagnitude then return end
    if not char or not char.Parent then return end
    if GKS.controller or GKS.jump then return end
    if GKCfg.manualFirst and GKInputActive() then return end
    local root = IS_Root(char)
    if root then
        local okDive, diving = pcall(GKM.Dive.IsDiveConstraintActive, root)
        if okDive and diving then
            GKS.moveOwned, GKS.moveChar = nil, nil
            return
        end
    end
    local bounded = GKS.constrainMove and GKS.constrainMove(char, owned) or owned
    local applied = pcall(GKM.Controllers.SetMoveCommand, char, bounded)
    if applied then GKS.moveOwned = bounded end
end

local function GKUnstick(char, root, context)
    local now = os.clock()
    if not GKS.posActive or not GKS.moveOwned or GKS.moveOwned.Magnitude < GKCfg.unstickMinMove then
        GKS.stuckPos = nil
        return
    end
    if not GKS.stuckPos then
        GKS.stuckPos = root.Position
        GKS.stuckAt = now
        return
    end
    if now - GKS.stuckAt < IS_Tune.StuckSample then return end
    local moved = GKFlat(root.Position - GKS.stuckPos).Magnitude
    GKS.stuckPos = root.Position
    GKS.stuckAt = now
    if moved >= IS_Tune.StuckMove then return end
    local exclusions = GKExclusions(char)
    local right, forward = context.right, context.forward
    local candidates = {
        right, -right, forward,
        GKUnit(forward + right, forward),
        GKUnit(forward - right, forward),
        -forward,
        GKUnit(-forward + right, -forward),
        GKUnit(-forward - right, -forward),
    }
    local origin = root.Position + Vector3.new(0, 1, 0)
    for _, side in ipairs(candidates) do
        if GKPathFree(origin, side * IS_Tune.StuckProbe, exclusions) then
            GKS.pushSide = side
            GKS.pushUntil = now + IS_Tune.StuckPush
            GKS.posKey = nil
            GKS.posActive = false
            return
        end
    end
end

local function GKReturnAfterRush(owner,context,root,char,carrier,now)
    local untilTime=GKS.miniRushReturnUntil or 0
    if now>=untilTime or owner==IS_LocalPlayer.UserId then GKS.miniRushReturnUntil=nil;return false end
    if not context then return false end
    if carrier and GKFlat(carrier.ball-root.Position).Magnitude<6 then return false end
    local home=context.goal.Position+context.forward*GKCfg.homeDepth
    if GKFlat(home-root.Position).Magnitude<=1.4 then GKS.miniRushReturnUntil=nil;return false end
    GKS.allowPositioning=false
    return GKS.moveHome(char,root)==true
end

local function GKTick(dt)
    if not GK.Enabled or not GK.Loaded or not GKS.allowed then return end
    dt = GKNum(dt) and math.clamp(dt, 0, GKCfg.dtClamp) or GKCfg.defaultDt
    local char = IS_LocalPlayer.Character
    local hum = IS_Humanoid(char)
    local root = IS_Root(char)
    if not (char and hum and root) or hum.Health <= 0 then
        GKReleaseAll()
        return
    end
    local okKeeper, keeper = pcall(GKM.Match.IsGoalkeeperCharacter, char)
    if not (okKeeper and keeper) then
        if GKS.wasKeeper then GKReleaseAll() end
        return
    end
    GKS.wasKeeper = true
    GKS.recovering = false
    GKUpdateJump(char, root, hum)
    if GKS.controller then
        GKS.allowPositioning = false
        GKStopMove()
        return
    end
    if os.clock() < GKS.manualUntil then
        GKS.allowPositioning = false
        return
    end
    if GKBlocked(char, root) then
        GKS.allowPositioning = false
        return
    end
    if GKS.jump and not GKS.jump.airborne then return end

    local context = GKContext(root, nil)
    local okOwner, owner = GKMatchOwner()
    local okBallId, ballId = pcall(GKM.Renderer.GetMatchBallId)
    local signature = tostring(okBallId and ballId) .. ":" .. tostring(okOwner and owner)
    if signature ~= GKS.ballSignature then
        GKS.ballSignature = signature
        GKS.lastFrame = nil
        GKS.coverFrame = nil
        GKS.nextPlanAt = 0
        GKStopMove()
    end

    if okOwner and owner ~= nil then
        -- Do not treat a teammate's later pass as an opponent interception.
        local currentCarrier=context and GKCarrier(root,context) or nil
        if not currentCarrier then GKS.lastOppCarrierAt=nil end
        GKS.lastFrame = nil
        if GKReturnAfterRush(owner,context,root,char,currentCarrier,os.clock()) then return end

        local okRush, rushed = pcall(GKTryRush, char, root, hum)
        if not okRush then
            GKS.rushKey = nil
        elseif rushed then
            GKS.coverFrame = nil
            GKS.pushSide = nil
            GKS.pushUntil = 0
            return
        end

        if GKS.pushSide and os.clock() < GKS.pushUntil then
            GKWriteMove(char, GKS.pushSide)
            return
        end
        GKS.pushSide = nil

        if owner == IS_LocalPlayer.UserId then
            GKS.allowPositioning = false
            GKStopMove()
            return
        end

        if GKCfg.positionAssist and GKCfg.preShotCover and context and not GKS.jump and not GKS.controller then
            local now = os.clock()
            local frame = GKS.coverFrame
            if not frame or now >= GKS.coverNext
                or frame.owner ~= owner or frame.root ~= root
                or frame.context.goal ~= context.goal then
                GKS.coverNext = now + GKCfg.coverRefresh
                local carrier = GKCarrier(root, context)
                local target = carrier and GKCoverTarget(context, carrier, root)
                frame = target and {
                    character = char, root = root, humanoid = hum, context = context,
                    coverTarget = target, coverOwner = carrier.owner, owner = carrier.owner,
                    state = { Position = carrier.ball },
                    flightKey = "OWNER:" .. tostring(carrier.owner),
                    readClock = now, eta = nil, goalPosition = nil,
                } or nil
                GKS.coverFrame = frame
            end
            if frame and frame.root == root and os.clock() - frame.readClock < GKCfg.frameAge then
                GKS.allowPositioning = true
                GKPosition(frame, dt)
                if GKS.allowPositioning then
                    GKUnstick(char, root, context)
                    return
                end
            end
        end
        GKS.allowPositioning = false
        if not GKS.moveHome(char,root) then GKStopMove() end
        return
    end

    GKS.coverFrame = nil
    GKS.rushKey = nil

    if GKS.pushSide and os.clock() < GKS.pushUntil then
        GKWriteMove(char, GKS.pushSide)
        return
    end
    GKS.pushSide = nil

    if os.clock() < GKS.nextPlanAt then
        if GKS.allowPositioning and GKS.lastFrame then GKPosition(GKS.lastFrame, dt) end
        return
    end

    local previousPos = GKS.lastPosFrame
    local f = GKSnapshot(char, root, hum)
    if not f then
        local held = previousPos
        if held and held.root == root and held.context
            and os.clock() - held.readClock < GKCfg.stateGapGrace then
            local bridge = table.clone(held)
            bridge.gapHold = true
            bridge.readClock = os.clock()
            GKS.allowPositioning = true
            GKPosition(bridge, dt)
            GKS.nextPlanAt = os.clock() + GKCfg.stateGapRetry
            return
        end
        GKS.lastFrame = nil
        GKS.allowPositioning = false
        if not GKS.moveHome(char,root) then GKStopMove() end
        GKS.nextPlanAt = os.clock() + GKCfg.idleRetry
        return
    end
    GKS.lastFrame = f
    f.plannerAnchor = os.clock()

    if GKLooseBallTick(char, root, hum, f) then return end

    if not f.eta or f.eta <= GKCfg.goalBuffer then
        if f.eta and GKOverheadThreat(f)
            and GKRequestJump(f,{kind="JUMP",delay=0,queueDelay=GKS.queueEstimate},true) then return end
        if f.eta and (GKDesperationShot(f) or GKEmergencyDive(f)) then return end
        GKS.allowPositioning = true
        GKPosition(f, dt)
        GKS.nextPlanAt = GKPlannerDeadline(f, nil)
        if context then GKUnstick(char, root, context) end
        return
    end
    if f.eta > GKCfg.diveWindow then
        GKS.allowPositioning = true
        GKPosition(f, dt)
        GKS.nextPlanAt = GKPlannerDeadline(f, nil)
        if context then GKUnstick(char, root, context) end
        return
    end

    local plan = GKPlan(f)
    if (not plan or plan.kind~="JUMP") and GKOverheadThreat(f) then
        local jump={kind="JUMP",delay=0,queueDelay=GKS.queueEstimate}
        if GKRequestJump(f,jump,not plan) then return end
    end
    GKS.nextPlanAt = GKPlannerDeadline(f, plan)
    if plan and plan.kind == "HOLD" then
        GKS.allowPositioning=false
        GKStopMove()
        if not GKConfirmHold(f) then GKS.nextPlanAt=0 end
        return
    end
    if not plan or os.clock() < GKS.nextActionAt then
        if not plan and (GKDesperationShot(f) or GKEmergencyDive(f)) then return end
        GKS.allowPositioning = true
        GKPosition(f, dt)
        return
    end

    GKS.allowPositioning = false
    if GKS.moveOwned then GKStopMove() end

    if plan.kind == "JUMP" or plan.kind == "JUMP_DIVE" then
        GKRequestJump(f, plan)
    elseif plan.delay > 0 then
        if not f.passIntercept and f.eta<=0.35 and GKDesperationShot(f) then return end
        GKS.nextPlanAt = math.min(GKS.nextPlanAt, f.readClock + plan.delay)
        GKS.allowPositioning = true
        GKPosition(f, dt)
    else
        GKRequestDive(f, plan, false)
    end
end

local function GKSetEnabled(state)
    GK.Enabled = state == true
    if GK.Enabled then
        if not GKLoad() then
            GK.Enabled = false
            IS_Notify("Auto GK", GK.Detail, "Error", 6)
            return false
        end
        GKS.nextPlanAt = 0
    else
        GKReleaseAll()
    end
    return true
end


-- Adapter entry points; retain the original planner and position assist.
local API={requested=false,lastError=nil}
local cameraBind="IllegalAkiraGKBallCamera"
-- Release any camera lock left by an earlier adapter.
IS_RunService:UnbindFromRenderStep(cameraBind)
function API.setEnabled(enabled)
 if not IS_Running then return false end
 API.requested=enabled==true
 if API.requested and not IS_M.BarricadeStrikes then
  IS_M.BarricadeStrikes=IS_LoadModule("Modules.Items.BarricadeStrikes")
 end
 local ok,result=pcall(GKSetEnabled,API.requested)
 if not ok then API.lastError=tostring(result);GK.Enabled=false;return false end
 if not IS_Running or not API.requested then
  GK.Enabled=false
  if GK.Loaded then pcall(GKReleaseAll) end
  return false
 end
 if not result then API.lastError=GK.Detail;return false end
 API.lastError=nil
 return true
end
function API.isEnabled() return IS_Running and GK.Enabled and GK.Loaded end
function API.setThreatProvider(provider) GKS.threatProvider=type(provider)=="function" and provider or nil end
function API.setShotActive(value) GKS.shotActive=value==true end
function API.setEligible(value)
 local allowed=value==true
 if GKS.allowed==allowed then return end
 GKS.allowed=allowed
 if not allowed then
  if GK.Loaded then pcall(GKReleaseAll) end
  GKS.wasKeeper=false
  GKS.recovering=false
 end
end
function API.recover()
 if not API.isEnabled() or not GKS.allowed or GKS.controller or GKS.jump then return false end
 local character=IS_LocalPlayer.Character
 local root=IS_Root(character)
 local humanoid=IS_Humanoid(character)
 if not root or not humanoid or humanoid.Health<=0 then return false end
 GKS.recovering=true
 return GKS.moveHome(character,root)
end
function API.shutdown()
 API.requested=false
 IS_Running=false
 IS_RunService:UnbindFromRenderStep(cameraBind)
 GK.Enabled=false
 if GK.Loaded then pcall(GKReleaseAll) end
 for _,connection in ipairs(IS_Connections) do pcall(function() connection:Disconnect() end) end
 table.clear(IS_Connections)
end
GKConnectObservers()
IS_Track(IS_UserInput.InputBegan:Connect(function(input,processed)
 if not IS_Running or processed or not GK.Enabled then return end
 for _,key in ipairs({Enum.KeyCode.E,Enum.KeyCode.Space,Enum.KeyCode.Q}) do
  if input.KeyCode==key then
   GKS.manualUntil=os.clock()+GKCfg.manualActionGrace
   GKS.allowPositioning=false
   GKStopMove()
   return
  end
 end
end))
IS_Track(IS_RunService.RenderStepped:Connect(function() if IS_Running then pcall(GKReapplyMove) end end))
if IS_RunService.PreSimulation then
 IS_Track(IS_RunService.PreSimulation:Connect(function() if IS_Running then pcall(GKReapplyMove) end end))
end
IS_Track(IS_RunService.Heartbeat:Connect(function(dt)
 if not IS_Running then return end
 local ok,err=pcall(GKTick,dt)
 if not ok then API.lastError=tostring(err) end
end))
return API

